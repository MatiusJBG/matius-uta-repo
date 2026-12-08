"""Transformaciones de la replicacion: Azure SQL -> Supabase (Postgres) y MongoDB Atlas.

El transporte es Apache Kafka (ver publicador.py y consumidor.py). Este modulo solo sabe COMO copiar una fila:
  - a Supabase: vuelve a leer el estado ACTUAL de la fila en Azure SQL y hace upsert (o delete si ya no existe),
  - a MongoDB: reconstruye el documento completo de la solicitud afectada (o el registro de auditoria).
Por leer siempre el estado actual, repetir o reordenar un evento es inofensivo (idempotente), que es lo que
exige la entrega "al menos una vez" de Kafka.
"""
import logging
import os
import sys

import psycopg
import pymongo
import pyodbc
from psycopg import sql as psql
from pymongo.errors import ConnectionFailure

from . import pg
from .db import _valor, conexion, fetch_all, fetch_one

log = logging.getLogger("replicador")

# tabla -> (clave, columnas copiadas a Supabase). No incluye usuario, rol, permiso ni notificacion.
TABLAS = {
    "paciente": ("id_paciente", ["id_paciente", "id_usuario", "cedula", "nombres", "apellidos", "fecha_nacimiento", "telefono"]),
    "medico": ("id_medico", ["id_medico", "id_usuario", "nombres", "apellidos", "especialidad", "registro_profesional"]),
    "tipo_examen": ("id_tipo_examen", ["id_tipo_examen", "codigo", "nombre", "descripcion", "unidad",
                                       "valor_referencia_min", "valor_referencia_max", "precio", "activo"]),
    "franja": ("id_franja", ["id_franja", "inicio", "fin", "activa"]),
    "cita": ("id_cita", ["id_cita", "id_paciente", "id_franja", "estado", "fecha_creacion"]),
    "solicitud": ("id_solicitud", ["id_solicitud", "codigo", "id_cita", "id_medico", "estado", "total", "fecha_creacion"]),
    "detalle_solicitud": ("id_detalle", ["id_detalle", "id_solicitud", "id_tipo_examen", "precio_unitario"]),
    "resultado": ("id_resultado", ["id_resultado", "id_detalle", "id_laboratorista", "valor_numerico", "valor_texto",
                                   "fuera_de_rango", "fecha_registro"]),
    "observacion": ("id_observacion", ["id_observacion", "id_solicitud", "id_medico", "texto", "fecha"]),
    "tratamiento": ("id_tratamiento", ["id_tratamiento", "id_solicitud", "id_medico", "diagnostico", "indicaciones",
                                       "fecha_inicio", "fecha_fin", "estado"]),
    "pago": ("id_pago", ["id_pago", "id_solicitud", "monto", "metodo", "estado", "motivo_rechazo", "fecha_creacion",
                         "fecha_actualizacion"]),
}

# Que solicitudes (documentos de Mongo) cambian cuando cambia una fila de cada tabla
SOLICITUDES_AFECTADAS = {
    "solicitud": "SELECT id_solicitud FROM dbo.solicitud WHERE id_solicitud = ?",
    "cita": "SELECT id_solicitud FROM dbo.solicitud WHERE id_cita = ?",
    "detalle_solicitud": "SELECT id_solicitud FROM dbo.detalle_solicitud WHERE id_detalle = ?",
    "resultado": "SELECT d.id_solicitud FROM dbo.resultado r JOIN dbo.detalle_solicitud d ON d.id_detalle = r.id_detalle WHERE r.id_resultado = ?",
    "observacion": "SELECT id_solicitud FROM dbo.observacion WHERE id_observacion = ?",
    "tratamiento": "SELECT id_solicitud FROM dbo.tratamiento WHERE id_tratamiento = ?",
    "pago": "SELECT id_solicitud FROM dbo.pago WHERE id_pago = ?",
    "franja": "SELECT s.id_solicitud FROM dbo.cita c JOIN dbo.solicitud s ON s.id_cita = c.id_cita WHERE c.id_franja = ?",
    "paciente": "SELECT s.id_solicitud FROM dbo.solicitud s JOIN dbo.cita c ON c.id_cita = s.id_cita WHERE c.id_paciente = ?",
    "medico": "SELECT id_solicitud FROM dbo.solicitud WHERE id_medico = ?",
    "tipo_examen": "SELECT id_solicitud FROM dbo.detalle_solicitud WHERE id_tipo_examen = ?",
}


def _entero(nombre, defecto):
    return int(os.environ.get(nombre, defecto))


def _mongo():
    cliente = pymongo.MongoClient(os.environ["MONGO_URI"], serverSelectionTimeoutMS=3000, connectTimeoutMS=3000)
    return cliente[os.environ.get("MONGO_DB", "lab_clinico")]


# ---------------------------------------------------------------- destino 1: Supabase

def _a_supabase(tabla: str, id_registro: int, conn_pg) -> None:
    pk, columnas = TABLAS[tabla]
    # Se lee sin conversion a JSON para conservar los tipos (fechas, decimales) al escribir en Postgres.
    with conexion() as conn:
        fila = conn.cursor().execute(f"SELECT {', '.join(columnas)} FROM dbo.{tabla} WHERE {pk} = ?", (id_registro,)).fetchone()
    if fila is None:  # la fila ya no existe en origen: se elimina tambien en destino
        conn_pg.execute(psql.SQL("DELETE FROM {} WHERE {} = %s").format(psql.Identifier(tabla), psql.Identifier(pk)),
                        (id_registro,))
        return
    valores = list(fila)
    consulta = psql.SQL("INSERT INTO {t} ({cols}) VALUES ({ph}) ON CONFLICT ({pk}) DO UPDATE SET {sets}").format(
        t=psql.Identifier(tabla),
        cols=psql.SQL(", ").join(map(psql.Identifier, columnas)),
        ph=psql.SQL(", ").join(psql.Placeholder() for _ in columnas),
        pk=psql.Identifier(pk),
        sets=psql.SQL(", ").join(psql.SQL("{c} = EXCLUDED.{c}").format(c=psql.Identifier(c)) for c in columnas if c != pk))
    conn_pg.execute(consulta, valores)


# ---------------------------------------------------------------- destino 2: MongoDB

def documento_solicitud(id_solicitud: int) -> dict | None:
    cab = fetch_one(
        "SELECT s.id_solicitud, s.codigo, s.estado, s.total, s.fecha_creacion, "
        "c.id_cita, c.estado AS estado_cita, f.inicio, f.fin, "
        "p.id_paciente, p.cedula, p.nombres AS p_nombres, p.apellidos AS p_apellidos, "
        "m.id_medico, m.nombres AS m_nombres, m.apellidos AS m_apellidos, m.especialidad "
        "FROM dbo.solicitud s JOIN dbo.cita c ON c.id_cita = s.id_cita JOIN dbo.franja f ON f.id_franja = c.id_franja "
        "JOIN dbo.paciente p ON p.id_paciente = c.id_paciente JOIN dbo.medico m ON m.id_medico = s.id_medico "
        "WHERE s.id_solicitud = ?", (id_solicitud,))
    if cab is None:
        return None
    examenes = fetch_all(
        "SELECT d.id_detalle, te.codigo, te.nombre, te.unidad, te.valor_referencia_min, te.valor_referencia_max, "
        "d.precio_unitario, r.valor_numerico, r.valor_texto, r.fuera_de_rango, r.fecha_registro, r.id_laboratorista "
        "FROM dbo.detalle_solicitud d JOIN dbo.tipo_examen te ON te.id_tipo_examen = d.id_tipo_examen "
        "LEFT JOIN dbo.resultado r ON r.id_detalle = d.id_detalle WHERE d.id_solicitud = ? ORDER BY d.id_detalle",
        (id_solicitud,))
    doc = {
        "_id": cab["id_solicitud"], "codigo": cab["codigo"], "estado": cab["estado"], "total": cab["total"],
        "fecha_creacion": cab["fecha_creacion"],
        "paciente": {"id_paciente": cab["id_paciente"], "cedula": cab["cedula"],
                     "nombre": f"{cab['p_nombres']} {cab['p_apellidos']}"},
        "medico": {"id_medico": cab["id_medico"], "nombre": f"{cab['m_nombres']} {cab['m_apellidos']}",
                   "especialidad": cab["especialidad"]},
        "cita": {"id_cita": cab["id_cita"], "estado": cab["estado_cita"], "inicio": cab["inicio"], "fin": cab["fin"]},
        "examenes": [{
            "id_detalle": e["id_detalle"], "codigo": e["codigo"], "nombre": e["nombre"], "unidad": e["unidad"],
            "referencia": {"min": e["valor_referencia_min"], "max": e["valor_referencia_max"]},
            "precio": e["precio_unitario"],
            "resultado": None if e["fecha_registro"] is None else {
                "valor_numerico": e["valor_numerico"], "valor_texto": e["valor_texto"],
                "fuera_de_rango": e["fuera_de_rango"], "fecha_registro": e["fecha_registro"],
                "id_laboratorista": e["id_laboratorista"]},
        } for e in examenes],
        "observaciones": fetch_all(
            "SELECT id_medico, texto, fecha FROM dbo.observacion WHERE id_solicitud = ? ORDER BY id_observacion", (id_solicitud,)),
        "tratamientos": fetch_all(
            "SELECT id_tratamiento, diagnostico, indicaciones, fecha_inicio, fecha_fin, estado FROM dbo.tratamiento "
            "WHERE id_solicitud = ? ORDER BY id_tratamiento", (id_solicitud,)),
        # Se omite la referencia de Stripe: no hace falta en la copia documental.
        "pagos": fetch_all(
            "SELECT id_pago, monto, metodo, estado, motivo_rechazo, fecha_creacion FROM dbo.pago "
            "WHERE id_solicitud = ? ORDER BY id_pago", (id_solicitud,)),
    }
    return doc


def _a_mongo_solicitud(id_solicitud: int, db) -> None:
    doc = documento_solicitud(id_solicitud)
    if doc is None:
        db.solicitudes.delete_one({"_id": id_solicitud})
    else:
        db.solicitudes.replace_one({"_id": id_solicitud}, doc, upsert=True)


def _a_mongo_auditoria(id_auditoria: int, db) -> None:
    fila = fetch_one("SELECT id_auditoria, fecha, id_usuario, rol, accion, entidad, id_entidad, detalle, instancia "
                     "FROM dbo.auditoria WHERE id_auditoria = ?", (id_auditoria,))
    if fila:
        fila["_id"] = fila["id_auditoria"]
        db.auditoria.replace_one({"_id": fila["_id"]}, fila, upsert=True)


INFRA = (psycopg.OperationalError, ConnectionFailure, pyodbc.OperationalError)  # destino o origen caido: se reintenta, no es error del dato


def carga_inicial() -> None:
    with conexion() as conn:
        conn.cursor().execute("EXEC dbo.sp_encolar_carga_inicial")
    log.info("Carga inicial encolada")


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    if "--carga-inicial" in sys.argv:
        carga_inicial()
