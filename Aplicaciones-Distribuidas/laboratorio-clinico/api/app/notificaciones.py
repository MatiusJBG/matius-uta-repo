"""Historial de notificaciones por correo del usuario."""
from flask import Blueprint, g, jsonify

from .db import fetch_all
from .security import requiere_permiso

bp = Blueprint("notificaciones", __name__, url_prefix="/api")


@bp.get("/notificaciones/mias")
@requiere_permiso("notificacion:ver_propias")
def mis_notificaciones():
    return jsonify(fetch_all(
        "SELECT n.id_notificacion, n.tipo, n.asunto, n.estado, n.intentos, n.detalle_error, "
        "n.fecha_creacion, n.fecha_envio, s.codigo AS codigo_solicitud "
        "FROM dbo.notificacion n LEFT JOIN dbo.solicitud s ON s.id_solicitud = n.id_solicitud "
        "WHERE n.id_usuario = ? ORDER BY n.id_notificacion DESC",
        (int(g.usuario["sub"]),),
    ))
