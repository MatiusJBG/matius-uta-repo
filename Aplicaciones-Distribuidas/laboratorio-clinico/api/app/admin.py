"""Monitoreo para el administrador."""
import psycopg
from flask import Blueprint, jsonify
from pymongo.errors import PyMongoError

from .consistencia import resumen
from .errors import ApiError
from .security import requiere_permiso

bp = Blueprint("admin", __name__, url_prefix="/api/admin")


@bp.get("/replicacion")
@requiere_permiso("reporte:administrativo")
def estado_replicacion():
    """Estado de la cola y comparacion de las tres bases."""
    try:
        return jsonify(resumen())
    except (psycopg.Error, PyMongoError):
        raise ApiError(503, "No se pudo consultar Supabase o MongoDB.")
