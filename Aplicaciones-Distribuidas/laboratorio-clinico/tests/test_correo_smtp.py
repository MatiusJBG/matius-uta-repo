"""Adaptador SMTP del correo: se prueba con un servidor falso (sin internet ni credenciales reales)."""
import importlib.util
import pathlib
import smtplib

import pytest

RUTA = pathlib.Path(__file__).resolve().parent.parent / "api" / "app" / "correo.py"
spec = importlib.util.spec_from_file_location("correo_smtp_bajo_prueba", RUTA)
correo = importlib.util.module_from_spec(spec)
spec.loader.exec_module(correo)


class SMTPFalso:
    enviados, login_con = [], None
    rechazar = False

    def __init__(self, host, puerto, timeout=None, context=None):
        self.host, self.puerto = host, puerto

    def __enter__(self):
        return self

    def __exit__(self, *a):
        return False

    def login(self, usuario, clave):
        if SMTPFalso.rechazar:
            raise smtplib.SMTPAuthenticationError(535, b"mal")
        SMTPFalso.login_con = (usuario, clave)

    def send_message(self, msg):
        SMTPFalso.enviados.append(msg)


@pytest.fixture(autouse=True)
def entorno(monkeypatch):
    SMTPFalso.enviados, SMTPFalso.login_con, SMTPFalso.rechazar = [], None, False
    monkeypatch.setattr(correo.smtplib, "SMTP_SSL", SMTPFalso)
    monkeypatch.setenv("CORREO", "smtp")
    monkeypatch.setenv("SMTP_USER", "lab@gmail.com")
    monkeypatch.setenv("SMTP_PASSWORD", "clave-de-aplicacion")


def test_envia_html_con_remitente_y_destinatario_correctos():
    mensaje_id = correo.enviar("paciente@example.com", "Ana Pérez", "Cita confirmada", "<p>Hola</p>")
    msg = SMTPFalso.enviados[0]
    assert "lab@gmail.com" in msg["From"] and "paciente@example.com" in msg["To"]
    assert msg["Subject"] == "Cita confirmada"
    assert "<p>Hola</p>" in msg.get_body(preferencelist=("html",)).get_content()
    assert mensaje_id == msg["Message-ID"]
    assert SMTPFalso.login_con == ("lab@gmail.com", "clave-de-aplicacion")


def test_credenciales_rechazadas_dan_un_error_claro_sin_filtrar_la_clave():
    SMTPFalso.rechazar = True
    with pytest.raises(correo.CorreoError) as exc:
        correo.enviar("paciente@example.com", "Ana", "x", "<p>x</p>")
    assert "clave-de-aplicacion" not in str(exc.value)


def test_sin_credenciales_no_intenta_enviar(monkeypatch):
    monkeypatch.setenv("SMTP_PASSWORD", "")
    with pytest.raises(correo.CorreoError):
        correo.enviar("paciente@example.com", "Ana", "x", "<p>x</p>")
    assert SMTPFalso.enviados == []
