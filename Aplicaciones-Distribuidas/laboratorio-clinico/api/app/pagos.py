"""Servicio de pagos.

El estado de un pago cambia por una de estas vias: el webhook de Stripe, la consulta del estado
del intento, o (solo con PASARELA=simulada, en desarrollo y pruebas) /api/pagos/{id}/simular.
Todas llaman al mismo procedimiento almacenado, que es idempotente y solo transita desde PENDIENTE.
"""
import json
import logging

import pyodbc
from flask import Blueprint, g, jsonify, request

from . import pasarela
from .auditoria import auditar
from .db import conexion, fetch_all, fetch_one
from .errors import ApiError
from .security import requiere_permiso

bp = Blueprint("pagos", __name__, url_prefix="/api")
log = logging.getLogger("pagos")

PAGO = ("SELECT p.id_pago, p.id_solicitud, s.codigo AS codigo_solicitud, p.monto, p.estado, "
        "p.referencia_externa, p.motivo_rechazo FROM dbo.pago p JOIN dbo.solicitud s ON s.id_solicitud = p.id_solicitud")


def _id_paciente() -> int:
    id_paciente = g.usuario.get("id_paciente")
    if not id_paciente:
        raise ApiError(403, "Esta operacion es solo para pacientes.")
    return id_paciente


def _pago_propio(id_pago: int) -> dict:
    pago = fetch_one(
        PAGO + " JOIN dbo.cita c ON c.id_cita = s.id_cita WHERE p.id_pago = ? AND c.id_paciente = ?",
        (id_pago, _id_paciente()),
    )
    if not pago:
        raise ApiError(404, "El pago no existe.")
    return pago


def _aplicar_estado(id_pago: int, estado: str, motivo: str | None, referencia: str | None) -> None:
    """Aplica una confirmacion de la pasarela. Si el pago ya estaba finalizado no lo cambia."""
    try:
        with conexion() as conn:
            conn.cursor().execute("EXEC dbo.sp_actualizar_estado_pago ?, ?, ?", (id_pago, estado, motivo))
    except pyodbc.Error as exc:
        if "50042" in str(exc):
            # Ejemplo: llego "exitoso" para un pago que ya habiamos rechazado. Se deja como esta y se avisa
            # para conciliar a mano (puede haber un cobro que no corresponde).
            log.error("CONCILIACION: pago %s ya finalizado, llego %s (ref %s)", id_pago, estado, referencia)
            return
        raise
    auditar("PAGO_" + estado, "pago", id_pago, "origen: pasarela" if not getattr(g, "usuario", None) else None)
    if estado == "RECHAZADO" and referencia:
        pasarela.cancelar(referencia)


@bp.get("/pagos/configuracion")
def configuracion_publica():
    """Que pasarela hay y, con Stripe, la clave publicable. Publico: el portal lo consulta antes de mostrar el formulario."""
    modo = pasarela.modo()
    clave = pasarela.clave_publicable() if modo == "stripe" else None
    if modo == "stripe" and not clave:
        raise ApiError(503, "Falta STRIPE_PUBLISHABLE_KEY (clave de prueba pk_test_).")
    return jsonify(pasarela=modo, clave_publicable=clave)


@bp.post("/pagos")
@requiere_permiso("pago:crear")
def crear_pago():
    cuerpo = request.get_json(silent=True)
    id_solicitud = cuerpo.get("id_solicitud") if isinstance(cuerpo, dict) else None
    if not isinstance(id_solicitud, int) or isinstance(id_solicitud, bool) or id_solicitud <= 0:
        raise ApiError(400, "Datos invalidos.", {"id_solicitud": "Debe ser un entero positivo."})
    modo = pasarela.modo()
    propia = fetch_one(
        "SELECT 1 AS ok FROM dbo.solicitud s JOIN dbo.cita c ON c.id_cita = s.id_cita "
        "WHERE s.id_solicitud = ? AND c.id_paciente = ?", (id_solicitud, _id_paciente()))
    if not propia:
        raise ApiError(404, "La solicitud no existe.")

    with conexion() as conn:
        id_pago = conn.cursor().execute(
            "SET NOCOUNT ON; DECLARE @id INT; EXEC dbo.sp_crear_pago ?, NULL, @id OUTPUT; SELECT @id;",
            (id_solicitud,)).fetchone()[0]
    pago = fetch_one(PAGO + " WHERE p.id_pago = ?", (id_pago,))

    secreto = None
    if not pago["referencia_externa"]:
        referencia, secreto = pasarela.crear_intento(id_pago, pago["monto"], pago["codigo_solicitud"])
        with conexion() as conn:
            conn.cursor().execute(
                "SET NOCOUNT ON; DECLARE @id INT; EXEC dbo.sp_crear_pago ?, ?, @id OUTPUT; SELECT @id;",
                (id_solicitud, referencia))
        pago["referencia_externa"] = referencia
    else:
        secreto = pasarela.client_secret(pago["referencia_externa"])

    auditar("PAGO_CREADO", "pago", id_pago, pago["codigo_solicitud"])
    respuesta = {"id_pago": id_pago, "id_solicitud": id_solicitud, "monto": pago["monto"],
                 "estado": pago["estado"], "pasarela": modo}
    if secreto:
        respuesta["client_secret"] = secreto   # lo usa la app cliente para confirmar el pago con la tarjeta
    return jsonify(respuesta), 201


@bp.get("/pagos/mios")
@requiere_permiso("pago:ver_propios")
def mis_pagos():
    return jsonify(fetch_all(
        "SELECT p.id_pago, p.id_solicitud, s.codigo AS codigo_solicitud, p.monto, p.estado, "
        "p.referencia_externa, p.motivo_rechazo, p.fecha_creacion "
        "FROM dbo.pago p JOIN dbo.solicitud s ON s.id_solicitud = p.id_solicitud "
        "JOIN dbo.cita c ON c.id_cita = s.id_cita WHERE c.id_paciente = ? ORDER BY p.id_pago DESC",
        (_id_paciente(),)))


@bp.get("/pagos/<int:id_pago>/estado")
@requiere_permiso("pago:ver_propios")
def estado_del_pago(id_pago: int):
    """Consulta el estado a la pasarela si el pago sigue pendiente (alternativa al webhook)."""
    pago = _pago_propio(id_pago)
    if pago["estado"] == "PENDIENTE" and pago["referencia_externa"]:
        nuevo, motivo = pasarela.consultar(pago["referencia_externa"])
        if nuevo:
            _aplicar_estado(id_pago, nuevo, motivo, pago["referencia_externa"])
            pago = _pago_propio(id_pago)
    return jsonify(id_pago=pago["id_pago"], estado=pago["estado"], motivo_rechazo=pago["motivo_rechazo"])


@bp.post("/pagos/<int:id_pago>/simular")
@requiere_permiso("pago:crear")
def simular(id_pago: int):
    if pasarela.modo() != "simulada":
        raise ApiError(404, "Recurso no encontrado.")
    pago = _pago_propio(id_pago)
    cuerpo = request.get_json(silent=True) or {}
    resultado = cuerpo.get("resultado")
    if resultado not in ("APROBADO", "RECHAZADO"):
        raise ApiError(400, "Datos invalidos.", {"resultado": "Debe ser APROBADO o RECHAZADO."})
    motivo = str(cuerpo.get("motivo", "Rechazado por la pasarela simulada"))[:200] if resultado == "RECHAZADO" else None
    with conexion() as conn:
        conn.cursor().execute("EXEC dbo.sp_actualizar_estado_pago ?, ?, ?", (id_pago, resultado, motivo))
    return jsonify(id_pago=id_pago, estado=resultado)


@bp.post("/pagos/webhook/stripe")
def webhook_stripe():
    """Lo llama Stripe. No usa token de sesion: se autentica con la firma del evento."""
    import os

    import stripe

    secreto = os.environ.get("STRIPE_WEBHOOK_SECRET", "")
    if not secreto:
        raise ApiError(503, "El webhook no esta configurado.")
    firma = request.headers.get("Stripe-Signature")
    if not firma:
        raise ApiError(400, "Falta la firma del evento.")
    cuerpo = request.get_data()
    try:
        stripe.Webhook.construct_event(cuerpo, firma, secreto)   # verifica firma y antiguedad (5 min)
    except (ValueError, stripe.SignatureVerificationError):
        raise ApiError(400, "Firma del evento invalida.")

    evento = json.loads(cuerpo)
    tipo = evento.get("type")
    estado = {"payment_intent.succeeded": "APROBADO", "payment_intent.payment_failed": "RECHAZADO"}.get(tipo)
    if not estado:
        return jsonify(recibido=True, ignorado=True)

    objeto = (evento.get("data") or {}).get("object") or {}
    pago = fetch_one("SELECT id_pago FROM dbo.pago WHERE referencia_externa = ?", (objeto.get("id"),))
    if not pago:
        return jsonify(recibido=True, ignorado=True)   # no es un pago nuestro: 200 para que Stripe no reintente
    motivo = ((objeto.get("last_payment_error") or {}).get("message") or "Pago rechazado")[:200] \
        if estado == "RECHAZADO" else None
    _aplicar_estado(pago["id_pago"], estado, motivo, objeto.get("id"))
    return jsonify(recibido=True)
