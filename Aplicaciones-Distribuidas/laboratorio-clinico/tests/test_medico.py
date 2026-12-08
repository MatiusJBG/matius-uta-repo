from conftest import api, flujo_con_resultados, nuevo_paciente, reservar_para


def test_medico_solo_ve_sus_solicitudes(medico1, medico2, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=False)
    mias = api("GET", "/api/medico/solicitudes", token=medico1["token"])
    assert mias.status_code == 200
    assert sol["id_solicitud"] in [s["id_solicitud"] for s in mias.json()]
    ajenas = api("GET", "/api/medico/solicitudes", token=medico2["token"]).json()
    assert sol["id_solicitud"] not in [s["id_solicitud"] for s in ajenas]


def test_lista_del_medico_exige_ser_medico(paciente, lab):
    assert api("GET", "/api/medico/solicitudes", token=paciente["token"]).status_code == 403
    assert api("GET", "/api/medico/solicitudes", token=lab["token"]).status_code == 403


def test_observacion_antes_de_tener_resultados_es_409(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"], ("GLU",))
    r = api("POST", f"/api/solicitudes/{sol['id_solicitud']}/observaciones", token=medico1["token"],
            json={"texto": "Muy pronto"})
    assert r.status_code == 409


def test_observacion_marca_la_solicitud_como_revisada(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    r = api("POST", f"/api/solicitudes/{sol['id_solicitud']}/observaciones", token=medico1["token"],
            json={"texto": "Glucosa elevada, repetir en 30 dias."})
    assert r.status_code == 201, r.text
    detalle = api("GET", f"/api/solicitudes/{sol['id_solicitud']}/resultados", token=medico1["token"]).json()
    assert detalle["estado"] == "REVISADA"
    assert detalle["observaciones"][0]["texto"].startswith("Glucosa elevada")


def test_observacion_vacia_es_400(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    r = api("POST", f"/api/solicitudes/{sol['id_solicitud']}/observaciones", token=medico1["token"], json={"texto": "  "})
    assert r.status_code == 400


def test_medico_ajeno_no_puede_observar(medico1, medico2, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    r = api("POST", f"/api/solicitudes/{sol['id_solicitud']}/observaciones", token=medico2["token"], json={"texto": "Intruso"})
    assert r.status_code == 403


def test_paciente_no_puede_observar(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    r = api("POST", f"/api/solicitudes/{sol['id_solicitud']}/observaciones", token=pac["token"], json={"texto": "Yo"})
    assert r.status_code == 403


def _tratamiento(**cambios):
    datos = {"diagnostico": "Glucosa alterada", "indicaciones": "Dieta y ejercicio", "fecha_inicio": "2026-11-20",
             "fecha_fin": "2026-12-20"}
    datos.update(cambios)
    return datos


def test_medico_define_tratamiento_y_el_paciente_lo_consulta(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    r = api("POST", f"/api/solicitudes/{sol['id_solicitud']}/tratamientos", token=medico1["token"], json=_tratamiento())
    assert r.status_code == 201, r.text
    mios = api("GET", "/api/tratamientos/mios", token=pac["token"])
    assert mios.status_code == 200
    t = next(x for x in mios.json() if x["codigo_solicitud"] == sol["codigo"])
    assert t["diagnostico"] == "Glucosa alterada"
    assert t["estado"] == "ACTIVO"
    # y tambien aparece en el detalle de resultados del paciente
    detalle = api("GET", f"/api/solicitudes/{sol['id_solicitud']}/resultados", token=pac["token"]).json()
    assert detalle["tratamientos"][0]["indicaciones"] == "Dieta y ejercicio"


def test_tratamiento_valida_fechas(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    url = f"/api/solicitudes/{sol['id_solicitud']}/tratamientos"
    assert api("POST", url, token=medico1["token"], json=_tratamiento(fecha_inicio="mañana")).status_code == 400
    assert api("POST", url, token=medico1["token"], json=_tratamiento(fecha_fin="2026-11-01")).status_code == 400
    assert api("POST", url, token=medico1["token"], json=_tratamiento(diagnostico="")).status_code == 400


def test_tratamiento_sin_fecha_fin_es_valido(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    datos = _tratamiento()
    del datos["fecha_fin"]
    assert api("POST", f"/api/solicitudes/{sol['id_solicitud']}/tratamientos", token=medico1["token"], json=datos).status_code == 201


def test_medico_ajeno_no_puede_definir_tratamiento(medico1, medico2, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    r = api("POST", f"/api/solicitudes/{sol['id_solicitud']}/tratamientos", token=medico2["token"], json=_tratamiento())
    assert r.status_code == 403


def test_tratamiento_requiere_resultados_listos(paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"], ("GLU",))
    r = api("POST", f"/api/solicitudes/{sol['id_solicitud']}/tratamientos", token=medico1["token"], json=_tratamiento())
    assert r.status_code == 409


def test_otro_paciente_no_ve_tratamientos_ajenos(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    api("POST", f"/api/solicitudes/{sol['id_solicitud']}/tratamientos", token=medico1["token"], json=_tratamiento())
    otro = nuevo_paciente()
    assert api("GET", "/api/tratamientos/mios", token=otro["token"]).json() == []
