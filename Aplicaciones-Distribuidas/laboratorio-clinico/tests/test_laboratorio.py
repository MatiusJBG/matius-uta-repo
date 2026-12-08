from conftest import (api, detalles_pendientes, flujo_con_resultados, nuevo_paciente, pagar, registrar,
                      reservar_para)


# ---------- laboratorista ----------

def test_laboratorista_ve_la_solicitud_pendiente(paciente, medico1, lab):
    sol = reservar_para(paciente, medico1["id_medico"], ("GLU", "COL"))
    det = detalles_pendientes(lab["token"], sol["id_solicitud"])
    assert set(det) == {"GLU", "COL"}


def test_pendientes_exige_permiso(paciente, medico1):
    assert api("GET", "/api/solicitudes/pendientes", token=paciente["token"]).status_code == 403
    assert api("GET", "/api/solicitudes/pendientes", token=medico1["token"]).status_code == 403


def test_resultado_fuera_de_rango_se_marca(paciente, medico1, lab):
    sol = reservar_para(paciente, medico1["id_medico"], ("GLU",))
    det = detalles_pendientes(lab["token"], sol["id_solicitud"])
    r = registrar(lab["token"], det["GLU"], valor_numerico=130)
    assert r.status_code == 201, r.text
    assert r.json()["fuera_de_rango"] is True


def test_resultado_dentro_de_rango(paciente, medico1, lab):
    sol = reservar_para(paciente, medico1["id_medico"], ("GLU",))
    det = detalles_pendientes(lab["token"], sol["id_solicitud"])
    assert registrar(lab["token"], det["GLU"], valor_numerico=85).json()["fuera_de_rango"] is False


def test_estado_de_la_solicitud_avanza_con_los_resultados(paciente, medico1, lab):
    sol = reservar_para(paciente, medico1["id_medico"], ("GLU", "COL"))
    det = detalles_pendientes(lab["token"], sol["id_solicitud"])
    assert registrar(lab["token"], det["GLU"], valor_numerico=90).json()["estado_solicitud"] == "EN_PROCESO"
    assert registrar(lab["token"], det["COL"], valor_numerico=150).json()["estado_solicitud"] == "RESULTADOS_LISTOS"


def test_resultado_duplicado_es_409(paciente, medico1, lab):
    sol = reservar_para(paciente, medico1["id_medico"], ("GLU",))
    det = detalles_pendientes(lab["token"], sol["id_solicitud"])
    assert registrar(lab["token"], det["GLU"], valor_numerico=90).status_code == 201
    assert registrar(lab["token"], det["GLU"], valor_numerico=95).status_code == 409


def test_resultado_sin_valor_es_400(paciente, medico1, lab):
    sol = reservar_para(paciente, medico1["id_medico"], ("GLU",))
    det = detalles_pendientes(lab["token"], sol["id_solicitud"])
    assert registrar(lab["token"], det["GLU"]).status_code == 400


def test_resultado_con_texto_para_examen_descriptivo(paciente, medico1, lab):
    sol = reservar_para(paciente, medico1["id_medico"], ("ORI",))
    det = detalles_pendientes(lab["token"], sol["id_solicitud"])
    r = registrar(lab["token"], det["ORI"], valor_texto="Aspecto claro")
    assert r.status_code == 201
    assert r.json()["fuera_de_rango"] is None


def test_resultado_de_detalle_inexistente_es_404(lab):
    assert registrar(lab["token"], 99999999, valor_numerico=1).status_code == 404


def test_registrar_exige_permiso_de_laboratorista(paciente, medico1, lab):
    sol = reservar_para(paciente, medico1["id_medico"], ("GLU",))
    det = detalles_pendientes(lab["token"], sol["id_solicitud"])
    assert registrar(medico1["token"], det["GLU"], valor_numerico=90).status_code == 403
    assert registrar(paciente["token"], det["GLU"], valor_numerico=90).status_code == 403


def test_una_solicitud_con_todos_sus_resultados_sale_de_pendientes(paciente, medico1, lab):
    sol = reservar_para(paciente, medico1["id_medico"], ("GLU",))
    det = detalles_pendientes(lab["token"], sol["id_solicitud"])
    registrar(lab["token"], det["GLU"], valor_numerico=90)
    pend = api("GET", "/api/solicitudes/pendientes", token=lab["token"]).json()
    assert sol["id_solicitud"] not in [s["id_solicitud"] for s in pend]


# ---------- consulta de resultados ----------

def test_paciente_no_ve_resultados_mientras_el_pago_no_este_aprobado(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=False)
    r = api("GET", f"/api/solicitudes/{sol['id_solicitud']}/resultados", token=pac["token"])
    assert r.status_code == 403
    assert "pago" in r.json()["mensaje"].lower()


def test_pago_rechazado_tampoco_libera_los_resultados(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=False)
    pagar(pac, sol["id_solicitud"], "RECHAZADO")
    assert api("GET", f"/api/solicitudes/{sol['id_solicitud']}/resultados", token=pac["token"]).status_code == 403


def test_paciente_ve_resultados_con_pago_aprobado(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    r = api("GET", f"/api/solicitudes/{sol['id_solicitud']}/resultados", token=pac["token"])
    assert r.status_code == 200, r.text
    cuerpo = r.json()
    assert cuerpo["codigo"] == sol["codigo"]
    glucosa = next(x for x in cuerpo["resultados"] if x["examen"] == "Glucosa en ayunas")
    assert glucosa["valor_numerico"] == 118
    assert glucosa["fuera_de_rango"] is True
    assert glucosa["unidad"] == "mg/dL"


def test_otro_paciente_no_ve_los_resultados(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    otro = nuevo_paciente()
    assert api("GET", f"/api/solicitudes/{sol['id_solicitud']}/resultados", token=otro["token"]).status_code == 404


def test_medico_tratante_ve_los_resultados_aun_sin_pago(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=False)
    r = api("GET", f"/api/solicitudes/{sol['id_solicitud']}/resultados", token=medico1["token"])
    assert r.status_code == 200, r.text
    assert len(r.json()["resultados"]) == 2


def test_medico_ajeno_no_ve_los_resultados(medico1, medico2, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    assert api("GET", f"/api/solicitudes/{sol['id_solicitud']}/resultados", token=medico2["token"]).status_code == 404


def test_laboratorista_no_consulta_resultados_de_pacientes(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    assert api("GET", f"/api/solicitudes/{sol['id_solicitud']}/resultados", token=lab["token"]).status_code == 403
