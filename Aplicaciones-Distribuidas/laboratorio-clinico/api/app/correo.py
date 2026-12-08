"""Envio de correos. CORREO=simulado (por defecto en local y pruebas), CORREO=brevo (API de Brevo) o
CORREO=smtp (cualquier servidor SMTP, p. ej. Gmail con contrasena de aplicacion)."""
import logging
import os
import smtplib
import ssl
import uuid
from email.message import EmailMessage
from email.utils import formataddr, make_msgid

import requests

log = logging.getLogger("correo")
BREVO_URL = "https://api.brevo.com/v3/smtp/email"


class CorreoError(Exception):
    pass


def enviar(destinatario: str, nombre: str, asunto: str, html: str) -> str:
    """Devuelve el identificador del mensaje. Lanza CorreoError si el envio falla."""
    modo = os.environ.get("CORREO", "")
    if modo == "simulado":
        # Para probar el reintento: el destinatario cuyo nombre empieza con "falla" siempre falla.
        if destinatario.split("@")[0].startswith("falla"):
            raise CorreoError("Fallo simulado de envio")
        log.info("[CORREO SIMULADO] para=%s asunto=%s", destinatario, asunto)
        return f"simulado-{uuid.uuid4().hex[:12]}"
    if modo == "brevo":
        return _enviar_brevo(destinatario, nombre, asunto, html)
    if modo == "smtp":
        return _enviar_smtp(destinatario, nombre, asunto, html)
    raise CorreoError("El servicio de correo no esta configurado (variable CORREO).")


def _enviar_brevo(destinatario, nombre, asunto, html) -> str:
    clave = os.environ.get("BREVO_API_KEY", "")
    remitente = os.environ.get("BREVO_SENDER_EMAIL", "")
    if not clave or not remitente:
        raise CorreoError("Faltan BREVO_API_KEY o BREVO_SENDER_EMAIL.")
    cuerpo = {
        "sender": {"email": remitente, "name": os.environ.get("BREVO_SENDER_NAME", "Laboratorio Clinico")},
        "to": [{"email": destinatario, "name": nombre or destinatario}],
        "subject": asunto,
        "htmlContent": html,
    }
    try:
        r = requests.post(BREVO_URL, json=cuerpo, timeout=10,
                          headers={"api-key": clave, "accept": "application/json"})
    except requests.RequestException as exc:
        raise CorreoError(f"No se pudo contactar a Brevo: {type(exc).__name__}") from exc
    if r.status_code >= 300:
        # El texto de error de Brevo no contiene la clave; se recorta para no llenar la base.
        raise CorreoError(f"Brevo respondio {r.status_code}: {r.text[:150]}")
    return str(r.json().get("messageId", ""))


def _enviar_smtp(destinatario, nombre, asunto, html) -> str:
    """SMTP con TLS. Puerto 465 = TLS directo; 587 = STARTTLS. En Gmail, SMTP_PASSWORD es una contrasena de aplicacion."""
    servidor = os.environ.get("SMTP_HOST", "smtp.gmail.com")
    puerto = int(os.environ.get("SMTP_PORT", "465"))
    usuario = os.environ.get("SMTP_USER", "")
    clave = os.environ.get("SMTP_PASSWORD", "")
    if not usuario or not clave:
        raise CorreoError("Faltan SMTP_USER o SMTP_PASSWORD.")
    msg = EmailMessage()
    msg["From"] = formataddr((os.environ.get("SMTP_FROM_NAME", "Laboratorio Clinico"), usuario))
    msg["To"] = formataddr((nombre or "", destinatario))
    msg["Subject"] = asunto
    msg["Message-ID"] = make_msgid(domain=usuario.split("@")[-1])
    msg.set_content("Este mensaje requiere un lector de correo con formato HTML.")
    msg.add_alternative(html, subtype="html")
    contexto = ssl.create_default_context()
    try:
        if puerto == 465:
            with smtplib.SMTP_SSL(servidor, puerto, timeout=15, context=contexto) as smtp:
                smtp.login(usuario, clave)
                smtp.send_message(msg)
        else:
            with smtplib.SMTP(servidor, puerto, timeout=15) as smtp:
                smtp.starttls(context=contexto)
                smtp.login(usuario, clave)
                smtp.send_message(msg)
    except smtplib.SMTPAuthenticationError as exc:
        raise CorreoError("El servidor SMTP rechazo el usuario o la contrasena de aplicacion.") from exc
    except (smtplib.SMTPException, OSError) as exc:
        raise CorreoError(f"No se pudo enviar por SMTP: {type(exc).__name__}") from exc
    return msg["Message-ID"]
