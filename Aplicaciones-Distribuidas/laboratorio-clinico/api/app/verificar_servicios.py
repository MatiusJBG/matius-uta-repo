"""Comprobacion manual de los servicios REALES (Stripe en modo de prueba y correo por Brevo o SMTP).

No forma parte de la suite automatica: usa internet y las claves del .env. Ejecutar con:
  PASARELA=stripe CORREO=smtp docker compose run --rm api1 python -m app.verificar_servicios
No imprime claves. Crea dos intentos de pago de 1,00 USD en modo de prueba y envia un correo al propio remitente.
"""
import os
import sys

from . import pasarela
from .correo import CorreoError, enviar
from .errors import ApiError


def _stripe():
    import stripe

    return stripe, pasarela._stripe()


def verificar_stripe() -> bool:
    ok = True
    try:
        pasarela.modo()
        referencia, secreto = pasarela.crear_intento(900001, 1.00, "SOL-PRUEBA")
    except ApiError as exc:
        print(f"[stripe] FALLO al crear el intento: {exc.mensaje}")
        return False
    print(f"[stripe] intento creado ({referencia[:7]}...), client_secret {'recibido' if secreto else 'AUSENTE'}")
    ok &= bool(secreto)

    stripe, _ = _stripe()
    # 1) Tarjeta de prueba que se aprueba
    stripe.PaymentIntent.confirm(referencia, payment_method="pm_card_visa")
    estado, motivo = pasarela.consultar(referencia)
    print(f"[stripe] tarjeta aprobada  -> consultar() = {estado}")
    ok &= estado == "APROBADO"

    # 2) Tarjeta de prueba que se rechaza
    referencia2, _ = pasarela.crear_intento(900002, 1.00, "SOL-PRUEBA")
    try:
        stripe.PaymentIntent.confirm(referencia2, payment_method="pm_card_chargeDeclined")
    except stripe.CardError:
        pass   # esperado: la tarjeta de prueba es rechazada
    estado, motivo = pasarela.consultar(referencia2)
    print(f"[stripe] tarjeta rechazada -> consultar() = {estado} ({motivo})")
    ok &= estado == "RECHAZADO"
    pasarela.cancelar(referencia2)
    return bool(ok)


def verificar_correo() -> bool:
    modo = os.environ.get("CORREO", "")
    destino = os.environ.get("SMTP_USER" if modo == "smtp" else "BREVO_SENDER_EMAIL", "")
    try:
        mensaje_id = enviar(destino, "Prueba", "Prueba del laboratorio clinico",
                            f"<p>Si lees esto, el envio por {modo} funciona.</p>")
    except CorreoError as exc:
        print(f"[correo/{modo}] FALLO: {exc}")
        return False
    print(f"[correo/{modo}] correo aceptado (id {mensaje_id}); revise la bandeja y la carpeta de spam")
    return True


if __name__ == "__main__":
    resultados = {"stripe": verificar_stripe(), "correo": verificar_correo()}
    print("Resumen:", {k: "OK" if v else "FALLO" for k, v in resultados.items()})
    sys.exit(0 if all(resultados.values()) else 1)
