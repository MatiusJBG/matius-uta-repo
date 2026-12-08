"""Servicio de examenes y resultados: cola del laboratorista, registro y consulta de resultados."""
from flask import Blueprint, Response, g, jsonify, request

from . import informes

from .auditoria import auditar
from .db import conexion, fetch_all, fetch_one
from .fuente import leer, leer_uno
from .errors import ApiError
from .security import requiere_permiso, requiere_sesion

bp = Blueprint("resultados", __name__, url_prefix="/api")


@bp.get("/solicitudes/pendientes")
@requiere_permiso("solicitud:ver_todas")
def pendientes():
    filas = fetch_all(
        """
        SELECT s.id_solicitud, s.codigo AS codigo_solicitud, s.estado, f.inicio,
               CONCAT(p.nombres, ' ', p.apellidos) AS paciente,
               d.id_detalle, te.codigo, te.nombre AS examen, te.unidad,
               te.valor_referencia_min, te.valor_referencia_max
        FROM dbo.solicitud s
        JOIN dbo.cita c               ON c.id_cita = s.id_cita
        JOIN dbo.franja f             ON f.id_franja = c.id_franja
        JOIN dbo.paciente p           ON p.id_paciente = c.id_paciente
        JOIN dbo.detalle_solicitud d  ON d.id_solicitud = s.id_solicitud
        JOIN dbo.tipo_examen te       ON te.id_tipo_examen = d.id_tipo_examen
        WHERE c.estado <> 'CANCELADA'
          AND NOT EXISTS (SELECT 1 FROM dbo.resultado r WHERE r.id_detalle = d.id_detalle)
        ORDER BY f.inicio, s.id_solicitud, d.id_detalle
        """
    )
    solicitudes: dict[int, dict] = {}
    for fila in filas:
        sol = solicitudes.setdefault(fila["id_solicitud"], {
            "id_solicitud": fila["id_solicitud"], "codigo_solicitud": fila["codigo_solicitud"],
            "estado": fila["estado"], "inicio": fila["inicio"], "paciente": fila["paciente"], "examenes": [],
        })
        sol["examenes"].append({k: fila[k] for k in (
            "id_detalle", "codigo", "examen", "unidad", "valor_referencia_min", "valor_referencia_max")})
    return jsonify(list(solicitudes.values()))


def _numero(valor):
    return isinstance(valor, (int, float)) and not isinstance(valor, bool)


@bp.post("/resultados")
@requiere_permiso("resultado:registrar")
def registrar_resultado():
    id_laboratorista = g.usuario.get("id_laboratorista")
    if not id_laboratorista:
        raise ApiError(403, "Esta operacion es solo para laboratoristas.")
    d = request.get_json(silent=True)
    if not isinstance(d, dict):
        raise ApiError(400, "El cuerpo debe ser un objeto JSON.")
    errores = {}
    id_detalle = d.get("id_detalle")
    if not isinstance(id_detalle, int) or isinstance(id_detalle, bool) or id_detalle <= 0:
        errores["id_detalle"] = "Debe ser un entero positivo."
    numerico, texto = d.get("valor_numerico"), d.get("valor_texto")
    if numerico is not None and not _numero(numerico):
        errores["valor_numerico"] = "Debe ser un numero."
    if texto is not None and (not isinstance(texto, str) or len(texto) > 200):
        errores["valor_texto"] = "Debe ser un texto de hasta 200 caracteres."
    if not errores and numerico is None and not (texto and texto.strip()):
        errores["valor"] = "Indique valor_numerico o valor_texto."
    if errores:
        raise ApiError(400, "Datos invalidos.", errores)

    with conexion() as conn:
        conn.cursor().execute(
            "EXEC dbo.sp_registrar_resultado ?, ?, ?, ?", (id_detalle, id_laboratorista, numerico, texto))
    fila = fetch_one(
        "SELECT r.fuera_de_rango, s.estado AS estado_solicitud FROM dbo.resultado r "
        "JOIN dbo.detalle_solicitud d ON d.id_detalle = r.id_detalle "
        "JOIN dbo.solicitud s ON s.id_solicitud = d.id_solicitud WHERE r.id_detalle = ?",
        (id_detalle,),
    )
    auditar("RESULTADO_REGISTRADO", "detalle_solicitud", id_detalle)
    return jsonify(id_detalle=id_detalle, fuera_de_rango=fila["fuera_de_rango"],
                   estado_solicitud=fila["estado_solicitud"]), 201


def datos_de_la_solicitud(id_solicitud: int) -> dict:
    """Resultados de una solicitud segun quien consulta (paciente propio con pago aprobado, o medico tratante)."""
    permisos = g.usuario.get("permisos", [])
    cabecera = leer_uno(
        "SELECT s.id_solicitud, s.codigo, s.estado, s.total, s.id_medico, c.id_paciente, "
        "CONCAT(p.nombres, ' ', p.apellidos) AS paciente, CONCAT(m.nombres, ' ', m.apellidos) AS medico, "
        "CASE WHEN EXISTS (SELECT 1 FROM dbo.pago pg WHERE pg.id_solicitud = s.id_solicitud AND pg.estado = 'APROBADO') "
        "     THEN 1 ELSE 0 END AS pagada "
        "FROM dbo.solicitud s JOIN dbo.cita c ON c.id_cita = s.id_cita "
        "JOIN dbo.paciente p ON p.id_paciente = c.id_paciente JOIN dbo.medico m ON m.id_medico = s.id_medico "
        "WHERE s.id_solicitud = ?",
        (id_solicitud,),
    )

    if "resultado:ver_propios" in permisos:
        # Paciente: solo sus solicitudes, y solo con el pago aprobado (RN-04).
        if not cabecera or cabecera["id_paciente"] != g.usuario.get("id_paciente"):
            raise ApiError(404, "La solicitud no existe.")
        if not cabecera["pagada"]:
            raise ApiError(403, "Los resultados se liberan cuando el pago este aprobado.")
    elif "resultado:ver_asignados" in permisos:
        # Medico: solo las solicitudes donde fue elegido como tratante.
        if not cabecera or cabecera["id_medico"] != g.usuario.get("id_medico"):
            raise ApiError(404, "La solicitud no existe.")
    else:
        raise ApiError(403, "No tiene permiso para esta operacion.")

    resultados = leer(
        "SELECT te.nombre AS examen, te.unidad, te.valor_referencia_min, te.valor_referencia_max, "
        "r.valor_numerico, r.valor_texto, r.fuera_de_rango, r.fecha_registro "
        "FROM dbo.detalle_solicitud d JOIN dbo.tipo_examen te ON te.id_tipo_examen = d.id_tipo_examen "
        "LEFT JOIN dbo.resultado r ON r.id_detalle = d.id_detalle WHERE d.id_solicitud = ? ORDER BY te.nombre",
        (id_solicitud,),
    )
    observaciones = leer(
        "SELECT o.texto, o.fecha, CONCAT(m.nombres, ' ', m.apellidos) AS medico FROM dbo.observacion o "
        "JOIN dbo.medico m ON m.id_medico = o.id_medico WHERE o.id_solicitud = ? ORDER BY o.fecha, o.id_observacion",
        (id_solicitud,),
    )
    tratamientos = leer(
        "SELECT id_tratamiento, diagnostico, indicaciones, fecha_inicio, fecha_fin, estado "
        "FROM dbo.tratamiento WHERE id_solicitud = ? ORDER BY id_tratamiento",
        (id_solicitud,),
    )
    return dict(
        id_solicitud=cabecera["id_solicitud"], codigo=cabecera["codigo"], estado=cabecera["estado"],
        paciente=cabecera["paciente"], medico=cabecera["medico"], total=cabecera["total"],
        resultados=resultados, observaciones=observaciones, tratamientos=tratamientos,
    )


@bp.get("/solicitudes/<int:id_solicitud>/resultados")
@requiere_sesion
def resultados_de_la_solicitud(id_solicitud: int):
    return jsonify(datos_de_la_solicitud(id_solicitud))


@bp.get("/solicitudes/<int:id_solicitud>/informe.pdf")
@requiere_permiso("reporte:resultados")
def informe_pdf(id_solicitud: int):
    datos = datos_de_la_solicitud(id_solicitud)   # mismas reglas de acceso que la consulta en pantalla
    auditar("INFORME_DESCARGADO", "solicitud", id_solicitud)
    return Response(informes.pdf_resultados(datos), mimetype="application/pdf",
                    headers={"Content-Disposition": f'attachment; filename="informe-{datos["codigo"]}.pdf"'})
