"""Pruebas de resiliencia: detienen contenedores reales (Azure SQL local, Supabase local, Mongo local) y
comprueban la contingencia y la recuperacion. Corren al final (nombre con zz) y siempre dejan todo encendido."""
import pathlib
import subprocess
import time

import pytest

from conftest import (api, esperar, flujo_con_resultados, login, mongo_db, nuevo_paciente, pg_uno, reservar_para,
                      SEED_PASSWORD)

RAIZ = pathlib.Path(__file__).resolve().parent.parent


def compose(*args):
    return subprocess.run(["docker", "compose", *args], cwd=RAIZ, capture_output=True, text=True, timeout=180)


def esperar_todas_las_apis_recuperadas(segundos=60):
    """Cada proceso de cada API tiene su propio circuito: se esperan 30 respuestas buenas SEGUIDAS (cubren todos los procesos)."""
    seguidas, limite = 0, time.time() + segundos
    while time.time() < limite and seguidas < 30:
        try:
            r = api("GET", "/api/examenes")
            seguidas = seguidas + 1 if r.status_code == 200 else 0
        except Exception:
            seguidas = 0
        time.sleep(0.05 if seguidas else 0.5)
    assert seguidas >= 30, "las APIs no se recuperaron a tiempo"


@pytest.fixture
def detener():
    """Detiene servicios y garantiza que se vuelvan a encender aunque la prueba falle."""
    detenidos = []

    def _detener(*servicios):
        assert compose("stop", *servicios).returncode == 0
        detenidos.extend(servicios)

    yield _detener
    if detenidos:
        compose("start", *detenidos)
        esperar(lambda: api("GET", "/health/db").status_code == 200, segundos=90, paso=2)
        esperar_todas_las_apis_recuperadas()


def _cola_vacia(token_admin):
    r = api("GET", "/api/admin/replicacion", token=token_admin)
    if r.status_code != 200:
        return False
    c = r.json()["cola"]
    return c["PENDIENTE"] + c["PROCESANDO"] + c["PUBLICADO"] == 0


def test_si_mongo_se_cae_la_plataforma_sigue_y_se_recupera(detener, medico1):
    detener("atlas")
    pac = nuevo_paciente()
    sol = reservar_para(pac, medico1["id_medico"])                       # la plataforma sigue operando
    esperar(lambda: pg_uno("SELECT 1 AS ok FROM solicitud WHERE id_solicitud = %s", (sol["id_solicitud"],)))
    compose("start", "atlas")
    doc = esperar(lambda: mongo_db().solicitudes.find_one({"_id": sol["id_solicitud"]}), segundos=60)
    assert doc["codigo"] == sol["codigo"]                                # el cambio llego cuando Mongo volvio


def test_si_supabase_se_cae_la_plataforma_sigue_y_se_recupera(detener, medico1):
    detener("supabase")
    pac = nuevo_paciente()
    sol = reservar_para(pac, medico1["id_medico"])
    esperar(lambda: mongo_db().solicitudes.find_one({"_id": sol["id_solicitud"]}))
    compose("start", "supabase")
    esperar(lambda: pg_uno("SELECT 1 AS ok FROM solicitud WHERE id_solicitud = %s", (sol["id_solicitud"],)), segundos=60)


def test_contingencia_con_azure_sql_caido(detener, token_admin, medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    pendiente = nuevo_paciente()
    sol_sin_pago = reservar_para(pendiente, medico1["id_medico"])
    esperar(lambda: _cola_vacia(token_admin), segundos=40)               # todo replicado antes del corte

    citas_antes = api("GET", "/api/citas/mias", token=pac["token"]).json()
    resultados_antes = api("GET", f"/api/solicitudes/{sol['id_solicitud']}/resultados", token=pac["token"]).json()
    medico_antes = api("GET", "/api/medico/solicitudes", token=medico1["token"]).json()

    detener("mssql")

    # --- consultas permitidas: salen de Supabase, en solo lectura ---
    r = api("GET", "/api/citas/mias", token=pac["token"])
    assert r.status_code == 200, r.text
    assert r.headers["X-Modo-Contingencia"] == "true"
    assert r.headers["X-Fuente"] == "supabase"
    assert [(c["id_cita"], c["estado_cita"], c["estado_pago"]) for c in r.json()] == \
           [(c["id_cita"], c["estado_cita"], c["estado_pago"]) for c in citas_antes]

    r = api("GET", f"/api/solicitudes/{sol['id_solicitud']}/resultados", token=pac["token"])
    assert r.status_code == 200, r.text
    assert r.headers["X-Fuente"] == "supabase"
    assert r.json()["resultados"] == resultados_antes["resultados"]

    r = api("GET", "/api/medico/solicitudes", token=medico1["token"])
    assert r.status_code == 200
    assert sol["id_solicitud"] in [s["id_solicitud"] for s in r.json()]
    assert len(r.json()) == len(medico_antes)

    # --- la regla del pago tambien rige en contingencia ---
    r = api("GET", f"/api/solicitudes/{sol_sin_pago['id_solicitud']}/resultados", token=pendiente["token"])
    assert r.status_code == 403

    # --- lo demas no esta disponible, con mensajes claros ---
    r = api("POST", "/api/citas", token=pac["token"], json={"id_franja": 1, "id_medico": 1, "examenes": [1]})
    assert r.status_code == 503
    assert "contingencia" in r.json()["mensaje"].lower()
    assert login(pac["correo"], pac["password"]).status_code == 503      # sin hashes fuera de Azure SQL
    assert api("GET", "/health/db").status_code == 503
    assert api("GET", "/health").status_code == 200

    compose("start", "mssql")
    esperar(lambda: api("GET", "/health/db").status_code == 200, segundos=90, paso=2)

    # --- recuperacion: vuelve a leer de Azure SQL ---
    # El vigilante comprueba cada pocos segundos si Azure SQL volvio y cierra el circuito: la recuperacion no es instantanea
    esperar_todas_las_apis_recuperadas()
    r = api("GET", "/api/citas/mias", token=pac["token"])
    assert r.status_code == 200
    assert r.headers.get("X-Fuente") != "supabase"
    assert login(pac["correo"], pac["password"]).status_code == 200


def test_si_kafka_se_cae_la_plataforma_sigue_y_los_cambios_llegan_al_volver(detener, medico1):
    """Los cambios quedan en la cola de Azure SQL (outbox) y se publican cuando Kafka vuelve."""
    detener("kafka")
    pac = nuevo_paciente()
    sol = reservar_para(pac, medico1["id_medico"])                       # reservar no depende de Kafka
    time.sleep(3)
    assert pg_uno("SELECT 1 AS ok FROM solicitud WHERE id_solicitud = %s", (sol["id_solicitud"],)) is None
    compose("start", "kafka")
    esperar(lambda: pg_uno("SELECT 1 AS ok FROM solicitud WHERE id_solicitud = %s", (sol["id_solicitud"],)), segundos=120, paso=2)
    doc = esperar(lambda: mongo_db().solicitudes.find_one({"_id": sol["id_solicitud"]}), segundos=60)
    assert doc["codigo"] == sol["codigo"]


def test_si_los_consumidores_de_mongo_se_caen_supabase_sigue_y_mongo_se_pone_al_dia(detener, medico1):
    """Cada destino tiene su propio grupo de Kafka: uno atrasado no frena al otro y luego retoma donde se quedo."""
    detener("consumidor-mongo1", "consumidor-mongo2")
    pac = nuevo_paciente()
    sol = reservar_para(pac, medico1["id_medico"])
    esperar(lambda: pg_uno("SELECT 1 AS ok FROM solicitud WHERE id_solicitud = %s", (sol["id_solicitud"],)), segundos=30)
    assert mongo_db().solicitudes.find_one({"_id": sol["id_solicitud"]}) is None
    compose("start", "consumidor-mongo1", "consumidor-mongo2")
    esperar(lambda: mongo_db().solicitudes.find_one({"_id": sol["id_solicitud"]}), segundos=60)


def test_con_azure_sql_caido_las_escrituras_fallan_rapido_con_mensaje_de_contingencia(detener, paciente, medico1):
    """Cortacircuitos: tras detectar la caida, la API responde 503 al instante en vez de esperar el plazo completo."""
    detener("mssql")
    for _ in range(40):                                  # las lecturas detectan la caida en cada proceso de cada API
        api("GET", "/api/citas/mias", token=paciente["token"])
    t0 = time.time()
    r = api("POST", "/api/citas", token=paciente["token"],
            json={"id_franja": 1, "id_medico": medico1["id_medico"], "examenes": [1]})
    assert r.status_code == 503, r.text
    assert "contingencia" in r.json()["mensaje"].lower()
    assert time.time() - t0 < 1.5
