from conftest import api, nuevo_paciente, pagar, reservar_para


def test_crear_pago_de_la_propia_solicitud(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"])
    r = api("POST", "/api/pagos", token=paciente["token"], json={"id_solicitud": sol["id_solicitud"]})
    assert r.status_code == 201, r.text
    assert r.json()["estado"] == "PENDIENTE"
    assert r.json()["monto"] == sol["total"]


def test_crear_pago_es_idempotente_mientras_este_pendiente(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"])
    a = api("POST", "/api/pagos", token=paciente["token"], json={"id_solicitud": sol["id_solicitud"]}).json()
    b = api("POST", "/api/pagos", token=paciente["token"], json={"id_solicitud": sol["id_solicitud"]}).json()
    assert a["id_pago"] == b["id_pago"]


def test_no_se_puede_pagar_la_solicitud_de_otro(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"])
    otro = nuevo_paciente()
    r = api("POST", "/api/pagos", token=otro["token"], json={"id_solicitud": sol["id_solicitud"]})
    assert r.status_code == 404


def test_pagar_exige_permiso(medico1, paciente):
    sol = reservar_para(paciente, medico1["id_medico"])
    r = api("POST", "/api/pagos", token=medico1["token"], json={"id_solicitud": sol["id_solicitud"]})
    assert r.status_code == 403


def test_pago_aprobado_aparece_en_mis_pagos(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"])
    id_pago = pagar(paciente, sol["id_solicitud"], "APROBADO")
    r = api("GET", "/api/pagos/mios", token=paciente["token"])
    assert r.status_code == 200
    pago = next(p for p in r.json() if p["id_pago"] == id_pago)
    assert pago["estado"] == "APROBADO"
    assert pago["codigo_solicitud"] == sol["codigo"]


def test_pago_rechazado_permite_reintentar_y_luego_aprobar(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"])
    primero = pagar(paciente, sol["id_solicitud"], "RECHAZADO")
    segundo = pagar(paciente, sol["id_solicitud"], "APROBADO")
    assert primero != segundo


def test_un_pago_finalizado_no_cambia_de_estado(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"])
    id_pago = pagar(paciente, sol["id_solicitud"], "APROBADO")
    r = api("POST", f"/api/pagos/{id_pago}/simular", token=paciente["token"], json={"resultado": "RECHAZADO"})
    assert r.status_code == 409


def test_repetir_la_misma_confirmacion_es_inofensivo(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"])
    id_pago = pagar(paciente, sol["id_solicitud"], "APROBADO")
    r = api("POST", f"/api/pagos/{id_pago}/simular", token=paciente["token"], json={"resultado": "APROBADO"})
    assert r.status_code == 200


def test_no_se_puede_crear_otro_pago_si_ya_esta_pagada(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"])
    pagar(paciente, sol["id_solicitud"], "APROBADO")
    r = api("POST", "/api/pagos", token=paciente["token"], json={"id_solicitud": sol["id_solicitud"]})
    assert r.status_code == 409


def test_simular_el_pago_de_otro_es_404(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"])
    id_pago = api("POST", "/api/pagos", token=paciente["token"], json={"id_solicitud": sol["id_solicitud"]}).json()["id_pago"]
    otro = nuevo_paciente()
    r = api("POST", f"/api/pagos/{id_pago}/simular", token=otro["token"], json={"resultado": "APROBADO"})
    assert r.status_code == 404


def test_simular_valida_el_resultado(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"])
    id_pago = api("POST", "/api/pagos", token=paciente["token"], json={"id_solicitud": sol["id_solicitud"]}).json()["id_pago"]
    r = api("POST", f"/api/pagos/{id_pago}/simular", token=paciente["token"], json={"resultado": "TAL_VEZ"})
    assert r.status_code == 400


def test_configuracion_publica_de_la_pasarela_no_expone_secretos():
    """La app cliente pregunta que pasarela hay y, con Stripe, cual es la clave PUBLICABLE (nunca la secreta)."""
    r = api("GET", "/api/pagos/configuracion")
    assert r.status_code == 200, r.text
    cfg = r.json()
    assert cfg["pasarela"] in ("simulada", "stripe")
    if cfg["pasarela"] == "simulada":
        assert cfg["clave_publicable"] is None
    else:
        assert cfg["clave_publicable"].startswith("pk_test_")
    assert "sk_" not in r.text and "whsec_" not in r.text
