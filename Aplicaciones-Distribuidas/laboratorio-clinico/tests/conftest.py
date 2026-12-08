"""Pruebas de integracion de caja negra: hablan con la plataforma completa a traves del
balanceador (lb -> Nginx -> API -> SQL Server), igual que lo haran los clientes.

Requisito: `docker compose up -d` en ejecucion. Se ejecutan con:
    .venv/bin/pytest tests -v
"""
import datetime as dt
import os
import random
import string

import psycopg
import pymongo
import pytest
import requests
from psycopg.rows import dict_row

BASE_URL = os.environ.get("API_URL", "http://127.0.0.1:8080")
# Contrasena de PRUEBA de los usuarios sembrados (documentada en db/03_datos_prueba.sql).
SEED_PASSWORD = os.environ.get("TEST_SEED_PASSWORD", "Lab2026!Prueba")
TEST_PASSWORD = "Prueba2026!x"
# Bases de la replicacion en local (contenedores equivalentes a Supabase y MongoDB Atlas, solo en 127.0.0.1).
SUPABASE_DSN = os.environ.get("TEST_SUPABASE_DSN", "postgresql://postgres:supabase_local_dev@127.0.0.1:5434/postgres")
MONGO_URI = os.environ.get("TEST_MONGO_URI", "mongodb://127.0.0.1:27018")


# Reservas creadas por las pruebas: al terminar la sesion se cancelan para no agotar las franjas.
RESERVAS = []


def api(method, path, token=None, **kwargs):
    headers = kwargs.pop("headers", {})
    if token:
        headers["Authorization"] = f"Bearer {token}"
    return requests.request(method, f"{BASE_URL}{path}", headers=headers, timeout=30, **kwargs)


def _sufijo(n=8):
    return "".join(random.choices(string.digits, k=n))


def datos_registro(**cambios):
    s = _sufijo()
    datos = {
        "cedula": f"98{s}",
        "nombres": "Paciente",
        "apellidos": f"Prueba {s}",
        "fecha_nacimiento": "1995-05-20",
        "telefono": "0991234567",
        "correo": f"test{s}@labclinico.test",
        "password": TEST_PASSWORD,
    }
    datos.update(cambios)
    return datos


def login(correo, password):
    return api("POST", "/api/auth/login", json={"correo": correo, "password": password})


@pytest.fixture
def paciente():
    """Registra un paciente nuevo y devuelve sus datos y su token."""
    datos = datos_registro()
    r = api("POST", "/api/auth/registro", json=datos)
    assert r.status_code == 201, r.text
    r = login(datos["correo"], datos["password"])
    assert r.status_code == 200, r.text
    return {**datos, "token": r.json()["token"]}


@pytest.fixture(scope="session")
def token_medico():
    r = login("medico1@labclinico.test", SEED_PASSWORD)
    assert r.status_code == 200, r.text
    return r.json()["token"]


@pytest.fixture(scope="session")
def token_admin():
    r = login("admin@labclinico.test", SEED_PASSWORD)
    assert r.status_code == 200, r.text
    return r.json()["token"]


_ADMIN = {}


def _token_admin():
    if "token" not in _ADMIN:
        r = login("admin@labclinico.test", SEED_PASSWORD)
        assert r.status_code == 200, r.text
        _ADMIN["token"] = r.json()["token"]
    return _ADMIN["token"]


def nueva_franja():
    """Crea una franja propia en una fecha lejana, asi las pruebas no dependen de las franjas
    sembradas ni las agotan aunque se repitan muchas veces."""
    for _ in range(50):
        inicio = (f"{random.randint(2042, 2090)}-{random.randint(1, 12):02d}-{random.randint(1, 28):02d}"
                  f"T{random.randint(0, 23):02d}:{random.choice((0, 30)):02d}:00")
        r = api("POST", "/api/franjas", token=_token_admin(), json={"inicio": inicio})
        if r.status_code == 201:
            return r.json()
        assert r.status_code == 409, r.text
    raise AssertionError("no se pudo crear una franja de prueba")


@pytest.fixture
def franja_libre(paciente):
    return nueva_franja()


@pytest.fixture
def medico_id(paciente):
    r = api("GET", "/api/medicos", token=paciente["token"])
    assert r.status_code == 200, r.text
    return r.json()[0]["id_medico"]


@pytest.fixture(scope="session")
def lab():
    r = login("lab1@labclinico.test", SEED_PASSWORD)
    assert r.status_code == 200, r.text
    return {"token": r.json()["token"], **r.json()["usuario"]}


def _sesion(correo):
    r = login(correo, SEED_PASSWORD)
    assert r.status_code == 200, r.text
    return {"token": r.json()["token"], **r.json()["usuario"]}


@pytest.fixture(scope="session")
def medico1():
    return _sesion("medico1@labclinico.test")


@pytest.fixture(scope="session")
def medico2():
    return _sesion("medico2@labclinico.test")


def ids_examenes(*codigos):
    catalogo = {e["codigo"]: e["id_tipo_examen"] for e in api("GET", "/api/examenes").json()}
    return [catalogo[c] for c in codigos]


def nuevo_paciente():
    d = datos_registro()
    assert api("POST", "/api/auth/registro", json=d).status_code == 201
    r = login(d["correo"], d["password"])
    assert r.status_code == 200, r.text
    return {**d, "token": r.json()["token"]}


def reservar_para(pac, id_medico, codigos=("GLU", "COL")):
    """Reserva una cita con una franja libre al azar y devuelve la respuesta ya decodificada."""
    franja = nueva_franja()
    r = api("POST", "/api/citas", token=pac["token"],
            json={"id_franja": franja["id_franja"], "id_medico": id_medico, "examenes": ids_examenes(*codigos)})
    assert r.status_code == 201, r.text
    RESERVAS.append((pac["token"], r.json()["id_cita"]))
    return r.json()


def detalles_pendientes(token_lab, id_solicitud):
    r = api("GET", "/api/solicitudes/pendientes", token=token_lab)
    assert r.status_code == 200, r.text
    sol = next(s for s in r.json() if s["id_solicitud"] == id_solicitud)
    return {e["codigo"]: e["id_detalle"] for e in sol["examenes"]}


def registrar(token_lab, id_detalle, **valor):
    return api("POST", "/api/resultados", token=token_lab, json={"id_detalle": id_detalle, **valor})


def pagar(pac, id_solicitud, resultado="APROBADO"):
    r = api("POST", "/api/pagos", token=pac["token"], json={"id_solicitud": id_solicitud})
    assert r.status_code == 201, r.text
    id_pago = r.json()["id_pago"]
    r = api("POST", f"/api/pagos/{id_pago}/simular", token=pac["token"], json={"resultado": resultado})
    assert r.status_code == 200, r.text
    return id_pago


def flujo_con_resultados(lab, id_medico, pagado=True):
    """Paciente reserva GLU y COL, el laboratorista registra ambos resultados y opcionalmente se paga."""
    pac = nuevo_paciente()
    sol = reservar_para(pac, id_medico, ("GLU", "COL"))
    det = detalles_pendientes(lab["token"], sol["id_solicitud"])
    assert registrar(lab["token"], det["GLU"], valor_numerico=118).status_code == 201
    assert registrar(lab["token"], det["COL"], valor_numerico=185).status_code == 201
    if pagado:
        pagar(pac, sol["id_solicitud"])
    return pac, sol


@pytest.fixture(scope="session", autouse=True)
def limpiar_reservas():
    yield
    for token, id_cita in RESERVAS:
        api("POST", f"/api/citas/{id_cita}/cancelar", token=token)


def esperar(condicion, segundos=30, paso=0.5):
    """Repite `condicion` hasta que devuelva un valor verdadero. La replicacion es asincrona."""
    import time
    limite = time.time() + segundos
    ultimo = None
    while time.time() < limite:
        try:
            ultimo = condicion()
        except (psycopg.OperationalError, pymongo.errors.PyMongoError, requests.RequestException) as exc:
            ultimo = f"servicio aun no disponible: {type(exc).__name__}"   # p. ej. mientras un contenedor arranca
        else:
            if ultimo:
                return ultimo
        time.sleep(paso)
    raise AssertionError(f"La condicion no se cumplio en {segundos}s (ultimo valor: {ultimo!r})")


def pg_todos(sql, params=()):
    with psycopg.connect(SUPABASE_DSN, row_factory=dict_row, connect_timeout=5) as conn:
        return conn.execute(sql, params).fetchall()


def pg_uno(sql, params=()):
    filas = pg_todos(sql, params)
    return filas[0] if filas else None


def mongo_db():
    return pymongo.MongoClient(MONGO_URI, serverSelectionTimeoutMS=3000)["lab_clinico"]
