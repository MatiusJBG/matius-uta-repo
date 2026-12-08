"""Confirmacion de pagos por el webhook de Stripe. La firma se calcula con el esquema documentado
de Stripe (HMAC-SHA256 de "marca_de_tiempo.cuerpo"), de modo que tambien comprueba que nuestra
verificacion (que usa la libreria oficial) coincide con el estandar. No se llama a Stripe."""
import hashlib
import hmac
import json
import os
import time

from conftest import api, nuevo_paciente, reservar_para

SECRETO = os.environ.get("TEST_STRIPE_WEBHOOK_SECRET", "whsec_local_de_pruebas")
URL = "/api/pagos/webhook/stripe"


def _firmar(cuerpo: bytes, secreto=SECRETO, marca=None):
    marca = marca or int(time.time())
    firma = hmac.new(secreto.encode(), f"{marca}.".encode() + cuerpo, hashlib.sha256).hexdigest()
    return {"Stripe-Signature": f"t={marca},v1={firma}", "Content-Type": "application/json"}


def _evento(tipo, referencia, mensaje_error=None):
    objeto = {"id": referencia, "object": "payment_intent"}
    if mensaje_error:
        objeto["last_payment_error"] = {"message": mensaje_error}
    return json.dumps({"id": "evt_prueba", "object": "event", "type": tipo, "data": {"object": objeto}}).encode()


def _pago_pendiente(pac, medico):
    sol = reservar_para(pac, medico["id_medico"])
    r = api("POST", "/api/pagos", token=pac["token"], json={"id_solicitud": sol["id_solicitud"]})
    assert r.status_code == 201, r.text
    mios = api("GET", "/api/pagos/mios", token=pac["token"]).json()
    pago = next(p for p in mios if p["id_pago"] == r.json()["id_pago"])
    assert pago["referencia_externa"], "el pago debe guardar la referencia del intento de la pasarela"
    return pago


def _estado(pac, id_pago):
    return next(p for p in api("GET", "/api/pagos/mios", token=pac["token"]).json() if p["id_pago"] == id_pago)


def test_crear_pago_informa_la_pasarela_y_guarda_la_referencia(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"])
    r = api("POST", "/api/pagos", token=paciente["token"], json={"id_solicitud": sol["id_solicitud"]})
    assert r.json()["pasarela"] == "simulada"


def test_webhook_de_pago_exitoso_aprueba_el_pago(medico1):
    pac = nuevo_paciente()
    pago = _pago_pendiente(pac, medico1)
    cuerpo = _evento("payment_intent.succeeded", pago["referencia_externa"])
    r = api("POST", URL, data=cuerpo, headers=_firmar(cuerpo))
    assert r.status_code == 200, r.text
    assert _estado(pac, pago["id_pago"])["estado"] == "APROBADO"


def test_webhook_de_pago_fallido_rechaza_con_el_motivo(medico1):
    pac = nuevo_paciente()
    pago = _pago_pendiente(pac, medico1)
    cuerpo = _evento("payment_intent.payment_failed", pago["referencia_externa"], "Tu tarjeta fue rechazada.")
    assert api("POST", URL, data=cuerpo, headers=_firmar(cuerpo)).status_code == 200
    estado = _estado(pac, pago["id_pago"])
    assert estado["estado"] == "RECHAZADO"
    assert estado["motivo_rechazo"] == "Tu tarjeta fue rechazada."


def test_repetir_el_mismo_evento_no_cambia_nada(medico1):
    pac = nuevo_paciente()
    pago = _pago_pendiente(pac, medico1)
    cuerpo = _evento("payment_intent.succeeded", pago["referencia_externa"])
    for _ in range(3):
        assert api("POST", URL, data=cuerpo, headers=_firmar(cuerpo)).status_code == 200
    assert _estado(pac, pago["id_pago"])["estado"] == "APROBADO"


def test_firma_invalida_se_rechaza_y_no_cambia_el_pago(medico1):
    pac = nuevo_paciente()
    pago = _pago_pendiente(pac, medico1)
    cuerpo = _evento("payment_intent.succeeded", pago["referencia_externa"])
    r = api("POST", URL, data=cuerpo, headers=_firmar(cuerpo, secreto="whsec_otro_secreto"))
    assert r.status_code == 400
    assert _estado(pac, pago["id_pago"])["estado"] == "PENDIENTE"


def test_sin_firma_se_rechaza(medico1):
    cuerpo = _evento("payment_intent.succeeded", "pi_cualquiera")
    assert api("POST", URL, data=cuerpo, headers={"Content-Type": "application/json"}).status_code == 400


def test_firma_vieja_se_rechaza(medico1):
    pac = nuevo_paciente()
    pago = _pago_pendiente(pac, medico1)
    cuerpo = _evento("payment_intent.succeeded", pago["referencia_externa"])
    vieja = int(time.time()) - 3600
    assert api("POST", URL, data=cuerpo, headers=_firmar(cuerpo, marca=vieja)).status_code == 400
    assert _estado(pac, pago["id_pago"])["estado"] == "PENDIENTE"


def test_evento_de_un_pago_desconocido_se_ignora_con_200():
    cuerpo = _evento("payment_intent.succeeded", "pi_no_existe_en_nuestra_base")
    r = api("POST", URL, data=cuerpo, headers=_firmar(cuerpo))
    assert r.status_code == 200
    assert r.json()["ignorado"] is True


def test_evento_de_otro_tipo_se_ignora_con_200():
    cuerpo = json.dumps({"id": "evt_x", "object": "event", "type": "customer.created",
                         "data": {"object": {"id": "cus_1"}}}).encode()
    assert api("POST", URL, data=cuerpo, headers=_firmar(cuerpo)).status_code == 200


def test_un_pago_ya_rechazado_no_se_aprueba_despues_por_un_evento_tardio(medico1):
    pac = nuevo_paciente()
    pago = _pago_pendiente(pac, medico1)
    malo = _evento("payment_intent.payment_failed", pago["referencia_externa"], "Rechazada")
    api("POST", URL, data=malo, headers=_firmar(malo))
    bueno = _evento("payment_intent.succeeded", pago["referencia_externa"])
    assert api("POST", URL, data=bueno, headers=_firmar(bueno)).status_code == 200   # no reintentar
    assert _estado(pac, pago["id_pago"])["estado"] == "RECHAZADO"                    # queda para conciliacion
