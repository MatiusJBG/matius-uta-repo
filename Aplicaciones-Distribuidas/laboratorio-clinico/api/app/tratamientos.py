"""Servicio de tratamientos: trabajo del medico tratante y consulta del paciente."""
import datetime as dt

from flask import Blueprint, g, jsonify, request

from .auditoria import auditar
from .db import conexion, fetch_all
from .fuente import leer
from .errors import ApiError
from .security import requiere_permiso

bp = Blueprint("tratamientos", __name__, url_prefix="/api")


def _id_medico() -> int:
    id_medico = g.usuario.get("id_medico")
    if not id_medico:
        raise ApiError(403, "Esta operacion es solo para medicos.")
    return id_medico


@bp.get("/medico/solicitudes")
@requiere_permiso("solicitud:ver_asignadas")
def solicitudes_del_medico():
    return jsonify(leer(
        """
        SELECT s.id_solicitud, s.codigo, s.estado, s.total, f.inicio,
               CONCAT(p.nombres, ' ', p.apellidos) AS paciente,
               (SELECT COUNT(*) FROM dbo.detalle_solicitud d WHERE d.id_solicitud = s.id_solicitud) AS examenes,
               (SELECT COUNT(*) FROM dbo.resultado r JOIN dbo.detalle_solicitud d ON d.id_detalle = r.id_detalle
                 WHERE d.id_solicitud = s.id_solicitud) AS con_resultado
        FROM dbo.solicitud s
        JOIN dbo.cita c     ON c.id_cita = s.id_cita
        JOIN dbo.franja f   ON f.id_franja = c.id_franja
        JOIN dbo.paciente p ON p.id_paciente = c.id_paciente
        WHERE s.id_medico = ? AND c.estado <> 'CANCELADA'
        ORDER BY f.inicio DESC
        """,
        (_id_medico(),),
    ))


@bp.post("/solicitudes/<int:id_solicitud>/observaciones")
@requiere_permiso("observacion:registrar")
def registrar_observacion(id_solicitud: int):
    id_medico = _id_medico()
    d = request.get_json(silent=True)
    texto = d.get("texto") if isinstance(d, dict) else None
    if not isinstance(texto, str) or not texto.strip() or len(texto) > 1000:
        raise ApiError(400, "Datos invalidos.", {"texto": "Es obligatorio y admite hasta 1000 caracteres."})
    with conexion() as conn:
        conn.cursor().execute("EXEC dbo.sp_registrar_observacion ?, ?, ?", (id_solicitud, id_medico, texto.strip()))
    auditar("OBSERVACION_REGISTRADA", "solicitud", id_solicitud)
    return jsonify(id_solicitud=id_solicitud, estado_solicitud="REVISADA"), 201


def _fecha(valor, campo, errores, obligatoria):
    if valor in (None, ""):
        if obligatoria:
            errores[campo] = "Es obligatoria."
        return None
    try:
        return dt.date.fromisoformat(str(valor))
    except ValueError:
        errores[campo] = "Use el formato AAAA-MM-DD."
        return None


@bp.post("/solicitudes/<int:id_solicitud>/tratamientos")
@requiere_permiso("tratamiento:registrar")
def crear_tratamiento(id_solicitud: int):
    id_medico = _id_medico()
    d = request.get_json(silent=True)
    if not isinstance(d, dict):
        raise ApiError(400, "El cuerpo debe ser un objeto JSON.")
    errores = {}
    diagnostico, indicaciones = d.get("diagnostico"), d.get("indicaciones")
    if not isinstance(diagnostico, str) or not diagnostico.strip() or len(diagnostico) > 500:
        errores["diagnostico"] = "Es obligatorio y admite hasta 500 caracteres."
    if not isinstance(indicaciones, str) or not indicaciones.strip() or len(indicaciones) > 2000:
        errores["indicaciones"] = "Es obligatorio y admite hasta 2000 caracteres."
    inicio = _fecha(d.get("fecha_inicio"), "fecha_inicio", errores, True)
    fin = _fecha(d.get("fecha_fin"), "fecha_fin", errores, False)
    if inicio and fin and fin < inicio:
        errores["fecha_fin"] = "No puede ser anterior a la fecha de inicio."
    if errores:
        raise ApiError(400, "Datos invalidos.", errores)
    with conexion() as conn:
        id_tratamiento = conn.cursor().execute(
            "SET NOCOUNT ON; DECLARE @id INT; EXEC dbo.sp_crear_tratamiento ?, ?, ?, ?, ?, ?, @id OUTPUT; SELECT @id;",
            (id_solicitud, id_medico, diagnostico.strip(), indicaciones.strip(), inicio, fin),
        ).fetchone()[0]
    auditar("TRATAMIENTO_CREADO", "tratamiento", id_tratamiento)
    return jsonify(id_tratamiento=id_tratamiento, estado_solicitud="REVISADA"), 201


@bp.get("/tratamientos/mios")
@requiere_permiso("tratamiento:ver_propios")
def mis_tratamientos():
    id_paciente = g.usuario.get("id_paciente")
    if not id_paciente:
        raise ApiError(403, "Esta operacion es solo para pacientes.")
    # Igual que los resultados, solo se muestran cuando el pago esta aprobado.
    return jsonify(fetch_all(
        """
        SELECT t.id_tratamiento, s.codigo AS codigo_solicitud, t.diagnostico, t.indicaciones,
               t.fecha_inicio, t.fecha_fin, t.estado, CONCAT(m.nombres, ' ', m.apellidos) AS medico
        FROM dbo.tratamiento t
        JOIN dbo.solicitud s ON s.id_solicitud = t.id_solicitud
        JOIN dbo.cita c      ON c.id_cita = s.id_cita
        JOIN dbo.medico m    ON m.id_medico = t.id_medico
        WHERE c.id_paciente = ?
          AND EXISTS (SELECT 1 FROM dbo.pago p WHERE p.id_solicitud = s.id_solicitud AND p.estado = 'APROBADO')
        ORDER BY t.id_tratamiento DESC
        """,
        (id_paciente,),
    ))
