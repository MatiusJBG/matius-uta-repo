"""Traduccion de errores a respuestas JSON claras.

Los procedimientos almacenados lanzan errores de negocio con codigos 50010 a 50061
(ver db/02_procedimientos.sql). Aqui se convierten en codigos HTTP, sin exponer
detalles internos de la base de datos.
"""
import re

import pyodbc
from flask import jsonify

CODIGOS_NEGOCIO = {
    50010: 400, 50011: 400, 50012: 400,          # datos de la reserva invalidos
    50013: 404, 50014: 404, 50015: 404,          # paciente, medico o franja inexistente
    50016: 409, 50017: 409,                      # franja pasada u ocupada
    50020: 409, 50021: 409,                      # cita no cancelable
    50030: 404, 50031: 409,                      # solicitud inexistente o ya pagada
    50040: 400, 50041: 404, 50042: 409,          # pagos
    50050: 404, 50051: 400, 50052: 409, 50053: 404,  # resultados
    50060: 403, 50061: 409,                      # medico tratante
}

# Restricciones unicas conocidas -> mensaje para el usuario
UNICOS = {
    "uq_usuario_correo": "El correo ya esta registrado.",
    "uq_paciente_cedula": "La cedula ya esta registrada.",
    "ux_cita_franja_vigente": "La franja ya fue reservada por otro paciente.",
    "uq_franja_inicio": "Ya existe una franja con ese inicio.",
    "uq_tipo_examen_codigo": "Ya existe un examen con ese codigo.",
    "uq_tipo_examen_nombre": "Ya existe un examen con ese nombre.",
    "uq_medico_registro": "El registro profesional ya esta registrado.",
}


class ApiError(Exception):
    def __init__(self, status: int, mensaje: str, errores: dict | None = None):
        super().__init__(mensaje)
        self.status = status
        self.mensaje = mensaje
        self.errores = errores


def _json_error(status, mensaje, errores=None):
    cuerpo = {"mensaje": mensaje}
    if errores:
        cuerpo["errores"] = errores
    return jsonify(cuerpo), status


def es_caida(exc: pyodbc.Error) -> bool:
    """La base no esta disponible (conexion, tiempo agotado, login, base en recuperacion), no es un defecto de una consulta."""
    estado = str(exc.args[0]) if exc.args else ""
    texto = str(exc)
    return (isinstance(exc, (pyodbc.OperationalError, pyodbc.InterfaceError)) or estado.startswith("08")
            or estado in ("HYT00", "HYT01", "28000", "HY000") or "(4060)" in texto or "(922)" in texto or "(18456)" in texto)


def traducir_error_sql(exc: pyodbc.Error) -> ApiError:
    texto = str(exc)

    # Error de negocio lanzado por un procedimiento: "... [SQL Server]Mensaje (50017) ..."
    m = re.search(r"\[SQL Server\](.*?) \((5\d{4})\)", texto, re.S)
    if m:
        return ApiError(CODIGOS_NEGOCIO.get(int(m.group(2)), 400), m.group(1).strip())

    # Violacion de restriccion unica (2601 indice, 2627 constraint)
    if "2601" in texto or "2627" in texto:
        for nombre, mensaje in UNICOS.items():
            if nombre in texto:
                return ApiError(409, mensaje)
        return ApiError(409, "El registro ya existe.")

    # Violacion de FK/CHECK
    if "547" in texto:
        return ApiError(400, "Los datos no cumplen las reglas de integridad.")

    # Interbloqueo que persistio tras los reintentos: es transitorio, se pide intentar de nuevo
    if "1205" in texto or "40001" in texto:
        return ApiError(503, "El sistema esta muy ocupado, intente de nuevo en unos segundos.")

    # Conexion, timeout, login o base en recuperacion: la base no responde
    if es_caida(exc):
        return ApiError(503, "Modo contingencia: la base principal no esta disponible. Solo se permiten consultas "
                             "de citas y resultados; intente de nuevo mas tarde.")

    # Cualquier otro error SQL es un defecto nuestro, no una caida de la base
    return ApiError(500, "Error interno del servidor.")


def registrar_manejadores(app):
    @app.errorhandler(ApiError)
    def _api_error(e):
        return _json_error(e.status, e.mensaje, e.errores)

    @app.errorhandler(pyodbc.Error)
    def _sql_error(e):
        api_error = traducir_error_sql(e)
        if api_error.status >= 500:
            app.logger.error("Error de base de datos: %s (SQLSTATE %s)", type(e).__name__, e.args[0] if e.args else "?")
        return _json_error(api_error.status, api_error.mensaje)

    @app.errorhandler(404)
    def _no_encontrado(_):
        return _json_error(404, "Recurso no encontrado.")

    @app.errorhandler(405)
    def _metodo(_):
        return _json_error(405, "Metodo no permitido.")

    @app.errorhandler(Exception)
    def _inesperado(e):
        app.logger.exception("Error inesperado")
        return _json_error(500, "Error interno del servidor.")
