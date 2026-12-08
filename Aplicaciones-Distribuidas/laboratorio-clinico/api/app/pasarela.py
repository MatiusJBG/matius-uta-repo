"""Pasarela de pago. PASARELA=simulada (local y pruebas) o PASARELA=stripe (Stripe en modo de prueba).

Con la pasarela simulada los "intentos de pago" son solo una referencia generada aqui y el estado
cambia por /api/pagos/{id}/simular o por el webhook. Con Stripe se crea un PaymentIntent real
(en modo de prueba) y el estado cambia por el webhook o consultando su estado.
"""
import logging
import os
import uuid

from .errors import ApiError

log = logging.getLogger("pasarela")


def modo() -> str:
    valor = os.environ.get("PASARELA", "")
    if valor not in ("simulada", "stripe"):
        raise ApiError(503, "La pasarela de pago no esta configurada.")
    return valor


def clave_publicable() -> str | None:
    """Clave PUBLICABLE de Stripe (pk_test_...) para que el navegador monte el formulario de tarjeta.
    Es publica por diseno; solo se entrega si es de prueba. La secreta nunca sale de la API."""
    clave = os.environ.get("STRIPE_PUBLISHABLE_KEY", "")
    return clave if clave.startswith("pk_test_") else None


def _stripe():
    import stripe

    clave = os.environ.get("STRIPE_SECRET_KEY", "")
    if not clave:
        raise ApiError(503, "Falta STRIPE_SECRET_KEY.")
    if not clave.startswith("sk_test_"):
        # Red de seguridad: este proyecto solo opera en modo de prueba, nunca con dinero real.
        raise ApiError(503, "Solo se admiten claves de prueba de Stripe (sk_test_).")
    stripe.api_key = clave
    return stripe


def _error_pasarela(exc) -> ApiError:
    log.error("Error de Stripe: %s", type(exc).__name__)
    return ApiError(502, "La pasarela de pago no respondio, intente nuevamente.")


def crear_intento(id_pago: int, monto, codigo_solicitud: str) -> tuple[str, str | None]:
    """Devuelve (referencia, client_secret). client_secret solo existe con Stripe."""
    if modo() == "simulada":
        return f"sim_{uuid.uuid4().hex[:20]}", None
    stripe = _stripe()
    try:
        pi = stripe.PaymentIntent.create(
            amount=int(round(float(monto) * 100)), currency="usd",
            automatic_payment_methods={"enabled": True, "allow_redirects": "never"},
            metadata={"id_pago": str(id_pago), "solicitud": codigo_solicitud},
            idempotency_key=f"lab-pago-{id_pago}",
        )
    except stripe.StripeError as exc:
        raise _error_pasarela(exc)
    return pi.id, pi.client_secret


def client_secret(referencia: str) -> str | None:
    if modo() != "stripe":
        return None
    stripe = _stripe()
    try:
        return stripe.PaymentIntent.retrieve(referencia).client_secret
    except stripe.StripeError as exc:
        raise _error_pasarela(exc)


def consultar(referencia: str) -> tuple[str | None, str | None]:
    """Estado segun la pasarela: ("APROBADO"|"RECHAZADO"|None, motivo). None = sigue pendiente."""
    if modo() != "stripe":
        return None, None
    stripe = _stripe()
    try:
        pi = stripe.PaymentIntent.retrieve(referencia)
    except stripe.StripeError as exc:
        raise _error_pasarela(exc)
    if pi.status == "succeeded":
        return "APROBADO", None
    if pi.status == "canceled":
        return "RECHAZADO", "Intento de pago cancelado"
    error = getattr(pi, "last_payment_error", None)
    if pi.status == "requires_payment_method" and error:
        return "RECHAZADO", getattr(error, "message", None) or "Pago rechazado"
    return None, None


def cancelar(referencia: str) -> None:
    """Cancela el intento para que un pago rechazado no se cobre despues. Es un esfuerzo: si falla, se registra."""
    if modo() != "stripe":
        return
    stripe = _stripe()
    try:
        stripe.PaymentIntent.cancel(referencia)
    except stripe.StripeError as exc:
        log.warning("No se pudo cancelar el intento %s: %s", referencia, type(exc).__name__)
