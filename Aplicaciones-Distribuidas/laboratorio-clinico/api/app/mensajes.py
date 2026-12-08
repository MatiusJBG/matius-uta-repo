"""Plantillas de los correos. Todo valor que viene de la base se escapa antes de ir al HTML."""
from html import escape


def _marco(titulo: str, cuerpo: str) -> str:
    return (
        '<div style="font-family:Arial,sans-serif;max-width:560px;margin:auto">'
        f'<h2 style="color:#2F5597">{escape(titulo)}</h2>{cuerpo}'
        '<hr><p style="color:#777;font-size:12px">Laboratorio Clinico. Mensaje automatico, no responda a este correo.</p>'
        "</div>"
    )


def componer(tipo: str, d: dict) -> tuple[str, str]:
    nombre = escape(d.get("nombre") or "paciente")
    codigo = escape(str(d.get("codigo") or ""))
    total = f"{d['total']:.2f}" if d.get("total") is not None else ""
    if tipo == "CITA_CONFIRMADA":
        return "Su cita ha sido confirmada", _marco("Cita confirmada", (
            f"<p>Hola {nombre}, su cita fue confirmada.</p>"
            f"<p><b>Solicitud:</b> {codigo}<br><b>Fecha y hora:</b> {escape(str(d.get('inicio') or ''))}"
            f"<br><b>Total a pagar:</b> ${total}</p><p>Puede realizar el pago desde el portal.</p>"))
    if tipo == "PAGO_APROBADO":
        return "Su pago fue aprobado", _marco("Pago aprobado", (
            f"<p>Hola {nombre}, recibimos su pago de ${total} de la solicitud {codigo}.</p>"
            "<p>Le avisaremos cuando sus resultados esten disponibles.</p>"))
    if tipo == "PAGO_RECHAZADO":
        motivo = escape(d.get("motivo") or "la pasarela no aprobo el pago")
        return "Su pago fue rechazado", _marco("Pago rechazado", (
            f"<p>Hola {nombre}, no pudimos procesar el pago de la solicitud {codigo}: {motivo}.</p>"
            "<p>Puede intentarlo nuevamente desde el portal.</p>"))
    if tipo == "RESULTADOS_LISTOS":
        return "Sus resultados estan disponibles", _marco("Resultados disponibles", (
            f"<p>Hola {nombre}, los resultados de la solicitud {codigo} ya estan disponibles.</p>"
            "<p>Ingrese al portal para consultarlos y descargar el informe.</p>"))
    return "Notificacion del laboratorio", _marco("Notificacion", f"<p>Hola {nombre}.</p>")
