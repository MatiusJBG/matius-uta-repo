"""Registro de auditoria: quien hizo que y cuando. Se guarda en Azure SQL y se replica a MongoDB Atlas.

Un fallo al auditar se registra en el log pero no impide la operacion del usuario.
Nunca se guardan contrasenas ni tokens en el detalle.
"""
import logging

from flask import current_app, g

from .db import conexion

log = logging.getLogger("auditoria")


def auditar(accion: str, entidad: str | None = None, id_entidad: int | None = None,
            detalle: str | None = None, usuario: dict | None = None) -> None:
    u = usuario if usuario is not None else getattr(g, "usuario", None)
    try:
        with conexion() as conn:
            conn.cursor().execute(
                "INSERT INTO dbo.auditoria (id_usuario, rol, accion, entidad, id_entidad, detalle, instancia) "
                "VALUES (?, ?, ?, ?, ?, ?, ?)",
                (int(u["sub"]) if u else None, u.get("rol") if u else None, accion, entidad, id_entidad,
                 (detalle or None) and detalle[:500], current_app.config["INSTANCE_NAME"]))
    except Exception as exc:  # noqa: BLE001
        log.error("No se pudo registrar la auditoria %s: %s", accion, type(exc).__name__)
