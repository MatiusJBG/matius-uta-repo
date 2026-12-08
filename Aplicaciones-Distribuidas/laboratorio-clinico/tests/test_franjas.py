import datetime as dt
import random

from conftest import api, nuevo_paciente, reservar_para


def _inicio_futuro():
    """Fecha lejana y hora de 30 en 30 minutos al azar, para no chocar con otras franjas."""
    dia = random.randint(1, 28)
    mes = random.randint(1, 12)
    hora = random.randint(0, 23)
    minuto = random.choice((0, 30))
    return f"2041-{mes:02d}-{dia:02d}T{hora:02d}:{minuto:02d}:00"


def _crear(token_admin, inicio=None):
    for _ in range(20):
        inicio = inicio or _inicio_futuro()
        r = api("POST", "/api/franjas", token=token_admin, json={"inicio": inicio})
        if r.status_code != 409 or inicio:
            return r, inicio
    raise AssertionError("no se encontro una franja libre")


def test_admin_crea_franja_de_30_minutos(token_admin):
    r, inicio = _crear(token_admin)
    assert r.status_code == 201, r.text
    cuerpo = r.json()
    assert cuerpo["inicio"] == inicio
    duracion = dt.datetime.fromisoformat(cuerpo["fin"]) - dt.datetime.fromisoformat(cuerpo["inicio"])
    assert duracion == dt.timedelta(minutes=30)


def test_la_franja_creada_aparece_como_libre(token_admin, paciente):
    r, inicio = _crear(token_admin)
    libres = api("GET", f"/api/franjas?fecha={inicio[:10]}", token=paciente["token"]).json()
    assert r.json()["id_franja"] in [f["id_franja"] for f in libres]


def test_no_se_repite_el_inicio(token_admin):
    r, inicio = _crear(token_admin)
    assert api("POST", "/api/franjas", token=token_admin, json={"inicio": inicio}).status_code == 409


def test_crear_franja_exige_permiso(paciente, medico1):
    assert api("POST", "/api/franjas", token=paciente["token"], json={"inicio": _inicio_futuro()}).status_code == 403
    assert api("POST", "/api/franjas", token=medico1["token"], json={"inicio": _inicio_futuro()}).status_code == 403
    assert api("POST", "/api/franjas", json={"inicio": _inicio_futuro()}).status_code == 401


def test_franja_valida_formato_y_horario(token_admin):
    assert api("POST", "/api/franjas", token=token_admin, json={"inicio": "manana"}).status_code == 400
    assert api("POST", "/api/franjas", token=token_admin, json={"inicio": "2041-05-05T10:15:00"}).status_code == 400
    assert api("POST", "/api/franjas", token=token_admin, json={}).status_code == 400


def test_no_se_crean_franjas_en_el_pasado(token_admin):
    assert api("POST", "/api/franjas", token=token_admin, json={"inicio": "2020-01-01T08:00:00"}).status_code == 400


def test_desactivar_franja_la_quita_de_las_libres(token_admin, paciente):
    r, inicio = _crear(token_admin)
    id_franja = r.json()["id_franja"]
    assert api("POST", f"/api/franjas/{id_franja}/desactivar", token=token_admin).status_code == 200
    libres = api("GET", f"/api/franjas?fecha={inicio[:10]}", token=paciente["token"]).json()
    assert id_franja not in [f["id_franja"] for f in libres]


def test_no_se_desactiva_una_franja_con_cita(token_admin, paciente, medico1):
    sol = reservar_para(paciente, medico1["id_medico"], ("GLU",))
    franja = api("GET", "/api/citas/mias", token=paciente["token"]).json()[0]
    # la franja de la cita: se obtiene por fecha y se comprueba que no se puede desactivar
    id_franja = _franja_de_cita(franja["id_cita"], token_admin)
    assert api("POST", f"/api/franjas/{id_franja}/desactivar", token=token_admin).status_code == 409


def _franja_de_cita(id_cita, token_admin):
    r = api("GET", f"/api/citas/{id_cita}", token=token_admin)
    assert r.status_code == 200, r.text
    return r.json()["id_franja"]


def test_desactivar_exige_permiso(paciente, token_admin):
    r, _ = _crear(token_admin)
    assert api("POST", f"/api/franjas/{r.json()['id_franja']}/desactivar", token=paciente["token"]).status_code == 403


def test_desactivar_franja_inexistente_es_404(token_admin):
    assert api("POST", "/api/franjas/99999999/desactivar", token=token_admin).status_code == 404
