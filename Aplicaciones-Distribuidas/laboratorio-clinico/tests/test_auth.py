from conftest import SEED_PASSWORD, TEST_PASSWORD, api, datos_registro, login


def test_registro_crea_paciente():
    r = api("POST", "/api/auth/registro", json=datos_registro())
    assert r.status_code == 201
    assert r.json()["id_paciente"] > 0


def test_registro_rechaza_correo_repetido():
    datos = datos_registro()
    assert api("POST", "/api/auth/registro", json=datos).status_code == 201
    repetido = datos_registro(correo=datos["correo"])
    r = api("POST", "/api/auth/registro", json=repetido)
    assert r.status_code == 409


def test_registro_rechaza_cedula_repetida():
    datos = datos_registro()
    assert api("POST", "/api/auth/registro", json=datos).status_code == 201
    r = api("POST", "/api/auth/registro", json=datos_registro(cedula=datos["cedula"]))
    assert r.status_code == 409


def test_registro_valida_cedula():
    r = api("POST", "/api/auth/registro", json=datos_registro(cedula="12ab"))
    assert r.status_code == 400
    assert "cedula" in r.json()["errores"]


def test_registro_valida_contrasena_corta():
    r = api("POST", "/api/auth/registro", json=datos_registro(password="corta"))
    assert r.status_code == 400
    assert "password" in r.json()["errores"]


def test_registro_valida_correo():
    r = api("POST", "/api/auth/registro", json=datos_registro(correo="no-es-un-correo"))
    assert r.status_code == 400


def test_login_entrega_token_con_rol_y_permisos(paciente):
    r = login(paciente["correo"], TEST_PASSWORD)
    assert r.status_code == 200
    cuerpo = r.json()
    assert cuerpo["token"]
    assert cuerpo["usuario"]["rol"] == "PACIENTE"
    assert "cita:reservar" in cuerpo["usuario"]["permisos"]
    assert "usuario:gestionar" not in cuerpo["usuario"]["permisos"]


def test_login_rechaza_contrasena_incorrecta(paciente):
    assert login(paciente["correo"], "otra-contrasena-123").status_code == 401


def test_login_rechaza_usuario_inexistente():
    assert login("nadie@labclinico.test", "cualquiera-123").status_code == 401


def test_usuario_sembrado_puede_iniciar_sesion():
    r = login("admin@labclinico.test", SEED_PASSWORD)
    assert r.status_code == 200
    assert r.json()["usuario"]["rol"] == "ADMINISTRADOR"


def test_yo_requiere_token():
    assert api("GET", "/api/auth/yo").status_code == 401
    assert api("GET", "/api/auth/yo", token="token-invalido").status_code == 401


def test_yo_incluye_el_nombre_para_saludar(paciente, medico1):
    r = api("GET", "/api/auth/yo", token=paciente["token"]).json()
    assert r["nombre"] == f"{paciente['nombres']} {paciente['apellidos']}"
    assert api("GET", "/api/auth/yo", token=medico1["token"]).json()["nombre"].startswith("Camila")


def test_yo_devuelve_el_usuario_del_token(paciente):
    r = api("GET", "/api/auth/yo", token=paciente["token"])
    assert r.status_code == 200
    assert r.json()["correo"] == paciente["correo"]
    assert r.json()["rol"] == "PACIENTE"
