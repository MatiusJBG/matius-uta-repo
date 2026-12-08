"""Servicio de citas: medicos, franjas libres, reserva y cancelacion."""
import datetime as dt
import json

from flask import Blueprint, g, jsonify, request

from .auditoria import auditar
from .db import conexion, fetch_all, fetch_one
from .fuente import leer
from .errors import ApiError
from .security import requiere_permiso, requiere_sesion

bp = Blueprint("citas", __name__, url_prefix="/api")


def _id_paciente() -> int:
    id_paciente = g.usuario.get("id_paciente")
    if not id_paciente:
        raise ApiError(403, "Esta operacion es solo para pacientes.")
    return id_paciente


@bp.get("/medicos")
@requiere_sesion
def medicos():
    return jsonify(fetch_all(
        "SELECT id_medico, CONCAT(nombres, ' ', apellidos) AS nombre, especialidad "
        "FROM dbo.medico ORDER BY apellidos, nombres"
    ))


@bp.get("/franjas")
@requiere_sesion
def franjas():
    try:
        fecha = dt.date.fromisoformat(request.args.get("fecha", ""))
    except ValueError:
        raise ApiError(400, "Indique la fecha con el formato AAAA-MM-DD.", {"fecha": "Fecha invalida."})
    # Las franjas estan en hora local de Ecuador (UTC-5).
    return jsonify(fetch_all(
        """
        SELECT f.id_franja, f.inicio, f.fin
        FROM dbo.franja f
        WHERE f.activa = 1
          AND CAST(f.inicio AS DATE) = ?
          AND f.inicio > DATEADD(HOUR, -5, SYSUTCDATETIME())
          AND NOT EXISTS (SELECT 1 FROM dbo.cita c WHERE c.id_franja = f.id_franja AND c.estado <> 'CANCELADA')
        ORDER BY f.inicio
        """,
        (fecha,),
    ))


def _validar_reserva(d) -> tuple[int, int, list[int]]:
    errores = {}
    if not isinstance(d, dict):
        raise ApiError(400, "El cuerpo debe ser un objeto JSON.")
    for campo in ("id_franja", "id_medico"):
        if not isinstance(d.get(campo), int) or isinstance(d.get(campo), bool) or d[campo] <= 0:
            errores[campo] = "Debe ser un entero positivo."
    examenes = d.get("examenes")
    if (not isinstance(examenes, list) or not examenes
            or not all(isinstance(e, int) and not isinstance(e, bool) and e > 0 for e in examenes)):
        errores["examenes"] = "Indique al menos un examen (lista de identificadores)."
    if errores:
        raise ApiError(400, "Datos invalidos.", errores)
    return d["id_franja"], d["id_medico"], sorted(set(examenes))


@bp.post("/citas")
@requiere_permiso("cita:reservar")
def reservar():
    id_paciente = _id_paciente()
    id_franja, id_medico, examenes = _validar_reserva(request.get_json(silent=True))
    with conexion() as conn:
        id_solicitud = conn.cursor().execute(
            "SET NOCOUNT ON; DECLARE @id INT; "
            "EXEC dbo.sp_reservar_cita ?, ?, ?, ?, @id OUTPUT; SELECT @id;",
            (id_paciente, id_franja, id_medico, json.dumps(examenes)),
        ).fetchone()[0]
    cita = fetch_one(
        "SELECT c.id_cita, s.id_solicitud, s.codigo, s.total, c.estado AS estado_cita, s.estado AS estado_solicitud "
        "FROM dbo.solicitud s JOIN dbo.cita c ON c.id_cita = s.id_cita WHERE s.id_solicitud = ?",
        (id_solicitud,),
    )
    auditar("CITA_RESERVADA", "cita", cita["id_cita"], f"solicitud {cita['codigo']}")
    return jsonify(cita), 201


@bp.get("/citas/mias")
@requiere_permiso("cita:ver_propias")
def mis_citas():
    return jsonify(leer(
        """
        SELECT c.id_cita, c.estado AS estado_cita, f.inicio, f.fin,
               s.id_solicitud, s.codigo, s.estado AS estado_solicitud, s.total,
               CONCAT(m.nombres, ' ', m.apellidos) AS medico,
               (SELECT STRING_AGG(te.nombre, ', ') FROM dbo.detalle_solicitud d
                  JOIN dbo.tipo_examen te ON te.id_tipo_examen = d.id_tipo_examen
                 WHERE d.id_solicitud = s.id_solicitud) AS examenes,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.pago p WHERE p.id_solicitud = s.id_solicitud AND p.estado = 'APROBADO')
                    THEN 'APROBADO'
                    ELSE (SELECT p.estado FROM dbo.pago p
                           WHERE p.id_pago = (SELECT MAX(p2.id_pago) FROM dbo.pago p2 WHERE p2.id_solicitud = s.id_solicitud))
               END AS estado_pago
        FROM dbo.cita c
        JOIN dbo.franja f    ON f.id_franja = c.id_franja
        JOIN dbo.solicitud s ON s.id_cita = c.id_cita
        JOIN dbo.medico m    ON m.id_medico = s.id_medico
        WHERE c.id_paciente = ?
        ORDER BY f.inicio DESC
        """,
        (_id_paciente(),),
    ))


@bp.post("/citas/<int:id_cita>/cancelar")
@requiere_permiso("cita:cancelar")
def cancelar(id_cita: int):
    id_paciente = _id_paciente()
    propia = fetch_one("SELECT 1 AS ok FROM dbo.cita WHERE id_cita = ? AND id_paciente = ?", (id_cita, id_paciente))
    if not propia:
        # No se distingue "no existe" de "es de otro": no se revela informacion ajena.
        raise ApiError(404, "La cita no existe.")
    with conexion() as conn:
        conn.cursor().execute("EXEC dbo.sp_cancelar_cita ?", (id_cita,))
    auditar("CITA_CANCELADA", "cita", id_cita)
    return jsonify(id_cita=id_cita, estado_cita="CANCELADA")


def _inicio_de_franja(d) -> dt.datetime:
    valor = d.get("inicio") if isinstance(d, dict) else None
    try:
        inicio = dt.datetime.fromisoformat(str(valor))
    except ValueError:
        raise ApiError(400, "Datos invalidos.", {"inicio": "Use el formato AAAA-MM-DDTHH:MM:SS."})
    if inicio.tzinfo is not None or inicio.minute not in (0, 30) or inicio.second != 0:
        raise ApiError(400, "Datos invalidos.", {"inicio": "Las franjas son de 30 minutos: la hora debe terminar en :00 o :30."})
    ahora_local = dt.datetime.now(dt.timezone.utc).replace(tzinfo=None) - dt.timedelta(hours=5)
    if inicio <= ahora_local:
        raise ApiError(400, "Datos invalidos.", {"inicio": "La franja debe ser futura."})
    return inicio


@bp.post("/franjas")
@requiere_permiso("franja:gestionar")
def crear_franja():
    inicio = _inicio_de_franja(request.get_json(silent=True))
    fin = inicio + dt.timedelta(minutes=30)
    with conexion() as conn:
        # SCOPE_IDENTITY y no OUTPUT: SQL Server no admite OUTPUT sin INTO en tablas con triggers (replicacion).
        id_franja = conn.cursor().execute(
            "SET NOCOUNT ON; INSERT INTO dbo.franja (inicio, fin) VALUES (?, ?); SELECT CAST(SCOPE_IDENTITY() AS INT);",
            (inicio, fin)).fetchone()[0]
    auditar("FRANJA_CREADA", "franja", id_franja, inicio.isoformat())
    return jsonify(id_franja=id_franja, inicio=inicio.isoformat(), fin=fin.isoformat()), 201


@bp.post("/franjas/<int:id_franja>/desactivar")
@requiere_permiso("franja:gestionar")
def desactivar_franja(id_franja: int):
    with conexion() as conn:
        # Mismo bloqueo que usa la reserva (UPDLOCK sobre la franja): no puede desactivarse a mitad de una reserva.
        codigo = conn.cursor().execute(
            """
            SET NOCOUNT ON; SET XACT_ABORT ON;
            DECLARE @r INT = 0;
            BEGIN TRANSACTION;
            IF NOT EXISTS (SELECT 1 FROM dbo.franja WITH (UPDLOCK, HOLDLOCK) WHERE id_franja = ?) SET @r = 404;
            ELSE IF EXISTS (SELECT 1 FROM dbo.cita WHERE id_franja = ? AND estado <> 'CANCELADA') SET @r = 409;
            ELSE UPDATE dbo.franja SET activa = 0 WHERE id_franja = ?;
            COMMIT TRANSACTION;
            SELECT @r;
            """,
            (id_franja, id_franja, id_franja),
        ).fetchone()[0]
    if codigo == 404:
        raise ApiError(404, "La franja no existe.")
    if codigo == 409:
        raise ApiError(409, "La franja tiene una cita vigente y no se puede desactivar.")
    auditar("FRANJA_DESACTIVADA", "franja", id_franja)
    return jsonify(id_franja=id_franja, activa=False)


@bp.get("/citas/<int:id_cita>")
@requiere_permiso("cita:ver_todas")
def detalle_cita(id_cita: int):
    cita = fetch_one(
        "SELECT c.id_cita, c.id_franja, c.id_paciente, c.estado AS estado_cita, f.inicio, s.id_solicitud, s.codigo "
        "FROM dbo.cita c JOIN dbo.franja f ON f.id_franja = c.id_franja "
        "LEFT JOIN dbo.solicitud s ON s.id_cita = c.id_cita WHERE c.id_cita = ?",
        (id_cita,),
    )
    if not cita:
        raise ApiError(404, "La cita no existe.")
    return jsonify(cita)
