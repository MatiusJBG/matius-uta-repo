"""Los correos se encolan en la base y los envia el proceso notificador (en pruebas, con el
modo simulado). Se comprueba por la API del paciente: GET /api/notificaciones/mias."""
import time

from conftest import (api, datos_registro, detalles_pendientes, login, nuevo_paciente, pagar, registrar,
                      reservar_para)


def _esperar(pac, tipo, estado, segundos=20):
    """Espera a que el notificador procese el correo y devuelve la notificacion."""
    limite = time.time() + segundos
    ultima = None
    while time.time() < limite:
        r = api("GET", "/api/notificaciones/mias", token=pac["token"])
        assert r.status_code == 200, r.text
        for n in r.json():
            if n["tipo"] == tipo:
                ultima = n
                if n["estado"] == estado:
                    return n
        time.sleep(0.5)
    raise AssertionError(f"{tipo} no llego a {estado} en {segundos}s; ultimo estado: {ultima}")


def test_notificaciones_exige_sesion_y_permiso(medico1):
    assert api("GET", "/api/notificaciones/mias").status_code == 401
    assert api("GET", "/api/notificaciones/mias", token=medico1["token"]).status_code == 403


def test_cita_confirmada_se_envia_una_sola_vez(medico1):
    pac = nuevo_paciente()
    reservar_para(pac, medico1["id_medico"])
    n = _esperar(pac, "CITA_CONFIRMADA", "ENVIADA")
    assert n["intentos"] == 1            # con dos notificadores, nunca se envia dos veces
    assert n["fecha_envio"] is not None
    assert n["detalle_error"] is None


def test_pago_aprobado_notifica_y_libera_resultados(medico1, lab):
    pac = nuevo_paciente()
    sol = reservar_para(pac, medico1["id_medico"], ("GLU",))
    det = detalles_pendientes(lab["token"], sol["id_solicitud"])
    registrar(lab["token"], det["GLU"], valor_numerico=90)
    pagar(pac, sol["id_solicitud"], "APROBADO")
    assert _esperar(pac, "PAGO_APROBADO", "ENVIADA")["intentos"] == 1
    assert _esperar(pac, "RESULTADOS_LISTOS", "ENVIADA")["intentos"] == 1


def test_pago_rechazado_notifica(medico1):
    pac = nuevo_paciente()
    sol = reservar_para(pac, medico1["id_medico"])
    pagar(pac, sol["id_solicitud"], "RECHAZADO")
    assert _esperar(pac, "PAGO_RECHAZADO", "ENVIADA")["intentos"] == 1


def test_cada_paciente_solo_ve_sus_notificaciones(medico1):
    a, b = nuevo_paciente(), nuevo_paciente()
    reservar_para(a, medico1["id_medico"])
    _esperar(a, "CITA_CONFIRMADA", "ENVIADA")
    assert api("GET", "/api/notificaciones/mias", token=b["token"]).json() == []


def test_un_envio_que_falla_se_reintenta_y_termina_en_error_sin_romper_la_reserva(medico1):
    # El correo simulado rechaza los destinatarios cuyo nombre empieza con "falla".
    datos = datos_registro()
    datos["correo"] = "falla" + datos["correo"]
    assert api("POST", "/api/auth/registro", json=datos).status_code == 201
    token = login(datos["correo"], datos["password"]).json()["token"]
    pac = {"token": token}
    reservar_para(pac, medico1["id_medico"])     # la reserva funciona aunque el correo falle
    n = _esperar(pac, "CITA_CONFIRMADA", "ERROR")
    assert n["intentos"] == 3
    assert n["detalle_error"]
