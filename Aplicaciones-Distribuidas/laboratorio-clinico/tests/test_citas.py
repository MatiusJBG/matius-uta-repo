import concurrent.futures

from conftest import RESERVAS, api, datos_registro, login, nueva_franja


def _reservar(token, franja, medico, examenes=(1,)):
    r = api("POST", "/api/citas", token=token,
            json={"id_franja": franja["id_franja"], "id_medico": medico, "examenes": list(examenes)})
    if r.status_code == 201:
        RESERVAS.append((token, r.json()["id_cita"]))
    return r


# ---------- catalogo y datos de apoyo ----------

def test_catalogo_de_examenes_es_publico():
    r = api("GET", "/api/examenes")
    assert r.status_code == 200
    examenes = r.json()
    assert len(examenes) >= 14
    glucosa = next(e for e in examenes if e["codigo"] == "GLU")
    assert glucosa["unidad"] == "mg/dL"
    assert glucosa["valor_referencia_min"] == 70


def test_medicos_requiere_sesion(paciente):
    assert api("GET", "/api/medicos").status_code == 401
    r = api("GET", "/api/medicos", token=paciente["token"])
    assert r.status_code == 200
    assert {"id_medico", "nombre", "especialidad"} <= set(r.json()[0])


def test_franjas_requiere_fecha_valida(paciente):
    assert api("GET", "/api/franjas?fecha=ayer", token=paciente["token"]).status_code == 400


def test_franjas_devuelve_solo_las_libres(paciente):
    franja = nueva_franja()
    libres = api("GET", f"/api/franjas?fecha={franja['inicio'][:10]}", token=paciente["token"]).json()
    assert franja["id_franja"] in [f["id_franja"] for f in libres]
    assert all({"id_franja", "inicio", "fin"} <= set(f) for f in libres)


# ---------- reserva ----------

def test_reservar_crea_solicitud_con_total(paciente, franja_libre, medico_id):
    examenes = api("GET", "/api/examenes").json()
    ids = [e["id_tipo_examen"] for e in examenes if e["codigo"] in ("GLU", "COL")]
    esperado = round(sum(e["precio"] for e in examenes if e["codigo"] in ("GLU", "COL")), 2)
    r = _reservar(paciente["token"], franja_libre, medico_id, ids)
    assert r.status_code == 201, r.text
    cuerpo = r.json()
    assert cuerpo["codigo"].startswith("SOL-")
    assert cuerpo["total"] == esperado
    assert cuerpo["estado_cita"] == "CONFIRMADA"


def test_reservar_exige_permiso(token_medico, franja_libre, medico_id):
    assert _reservar(token_medico, franja_libre, medico_id).status_code == 403


def test_reservar_exige_sesion(franja_libre, medico_id):
    assert _reservar(None, franja_libre, medico_id).status_code == 401


def test_reservar_sin_examenes_es_400(paciente, franja_libre, medico_id):
    r = _reservar(paciente["token"], franja_libre, medico_id, examenes=())
    assert r.status_code == 400


def test_reservar_examen_inexistente_es_400(paciente, franja_libre, medico_id):
    assert _reservar(paciente["token"], franja_libre, medico_id, examenes=(99999,)).status_code == 400


def test_reservar_franja_ocupada_es_409(paciente, franja_libre, medico_id):
    assert _reservar(paciente["token"], franja_libre, medico_id).status_code == 201
    otro = api("POST", "/api/auth/registro", json=(d := datos_registro()))
    assert otro.status_code == 201
    token_otro = login(d["correo"], d["password"]).json()["token"]
    r = _reservar(token_otro, franja_libre, medico_id)
    assert r.status_code == 409
    assert "franja" in r.json()["mensaje"].lower()


def test_la_franja_reservada_deja_de_aparecer_como_libre(paciente, franja_libre, medico_id):
    assert _reservar(paciente["token"], franja_libre, medico_id).status_code == 201
    fecha = franja_libre["inicio"][:10]
    libres = api("GET", f"/api/franjas?fecha={fecha}", token=paciente["token"]).json()
    assert franja_libre["id_franja"] not in [f["id_franja"] for f in libres]


# ---------- mis citas y cancelacion ----------

def test_mis_citas_lista_la_cita_reservada(paciente, franja_libre, medico_id):
    assert _reservar(paciente["token"], franja_libre, medico_id).status_code == 201
    r = api("GET", "/api/citas/mias", token=paciente["token"])
    assert r.status_code == 200
    assert len(r.json()) == 1
    assert r.json()[0]["estado_cita"] == "CONFIRMADA"
    assert r.json()[0]["estado_pago"] is None
    assert "Glucosa" in r.json()[0]["examenes"]      # nombres de los examenes, para mostrarlos en las apps


def test_cancelar_libera_la_franja(paciente, franja_libre, medico_id):
    id_cita = _reservar(paciente["token"], franja_libre, medico_id).json()["id_cita"]
    r = api("POST", f"/api/citas/{id_cita}/cancelar", token=paciente["token"])
    assert r.status_code == 200
    # la franja vuelve a poder reservarse
    assert _reservar(paciente["token"], franja_libre, medico_id).status_code == 201


def test_cancelar_dos_veces_es_409(paciente, franja_libre, medico_id):
    id_cita = _reservar(paciente["token"], franja_libre, medico_id).json()["id_cita"]
    assert api("POST", f"/api/citas/{id_cita}/cancelar", token=paciente["token"]).status_code == 200
    assert api("POST", f"/api/citas/{id_cita}/cancelar", token=paciente["token"]).status_code == 409


def test_no_se_puede_cancelar_la_cita_de_otro(paciente, franja_libre, medico_id):
    id_cita = _reservar(paciente["token"], franja_libre, medico_id).json()["id_cita"]
    d = datos_registro()
    assert api("POST", "/api/auth/registro", json=d).status_code == 201
    token_otro = login(d["correo"], d["password"]).json()["token"]
    assert api("POST", f"/api/citas/{id_cita}/cancelar", token=token_otro).status_code == 404


# ---------- concurrencia a traves de toda la plataforma ----------

def test_reservas_simultaneas_de_la_misma_franja_solo_deja_pasar_una(paciente, franja_libre, medico_id):
    tokens = []
    for _ in range(4):
        d = datos_registro()
        assert api("POST", "/api/auth/registro", json=d).status_code == 201
        tokens.append(login(d["correo"], d["password"]).json()["token"])

    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        respuestas = list(pool.map(lambda t: _reservar(t, franja_libre, medico_id), tokens))

    codigos = sorted(r.status_code for r in respuestas)
    assert codigos == [201, 409, 409, 409], codigos
    # limpieza: libera la franja
    ganadora = next(r for r in respuestas if r.status_code == 201).json()["id_cita"]
    ganador_token = tokens[[r.status_code for r in respuestas].index(201)]
    api("POST", f"/api/citas/{ganadora}/cancelar", token=ganador_token)
