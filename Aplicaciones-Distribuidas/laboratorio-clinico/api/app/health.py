import time

from flask import Blueprint, current_app, jsonify

from .db import get_connection

bp = Blueprint("health", __name__)


@bp.get("/health")
def liveness():
    """El proceso esta vivo. Es lo que consultan Nginx y el balanceador."""
    return jsonify(status="ok", instance=current_app.config["INSTANCE_NAME"])


@bp.get("/health/db")
def readiness():
    """Indica si la base principal responde. Base para la deteccion de contingencia."""
    inicio = time.perf_counter()
    try:
        conn = get_connection()
        try:
            conn.cursor().execute("SELECT 1").fetchone()
        finally:
            conn.close()
    except Exception as exc:  # noqa: BLE001 - cualquier fallo significa base no disponible
        return (
            jsonify(status="down", instance=current_app.config["INSTANCE_NAME"], error=type(exc).__name__),
            503,
        )
    ms = round((time.perf_counter() - inicio) * 1000, 1)
    return jsonify(status="ok", instance=current_app.config["INSTANCE_NAME"], latency_ms=ms)
