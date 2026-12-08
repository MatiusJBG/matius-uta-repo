import random
import string

from conftest import TEST_PASSWORD, api, datos_registro, login


def _correo():
    return f"adm{''.join(random.choices(string.digits, k=9))}@labclinico.test"


def _usuario(rol, **extra):
    d = {"correo": _correo(), "password": TEST_PASSWORD, "rol": rol, "nombres": "Persona", "apellidos": "De Prueba"}
    if rol == "MEDICO":
        d.update(especialidad="Pediatria", registro_profesional="REG-" + "".join(random.choices(string.digits, k=8)))
    d.update(extra)
    return d


# ---------- usuarios ----------

def test_listar_usuarios_exige_permiso(token_admin, paciente, medico1):
    r = api("GET", "/api/admin/usuarios", token=token_admin)
    assert r.status_code == 200
    assert "admin@labclinico.test" in [u["correo"] for u in r.json()]
    assert all("password" not in str(u).lower() for u in r.json())
    assert api("GET", "/api/admin/usuarios", token=paciente["token"]).status_code == 403
    assert api("GET", "/api/admin/usuarios", token=medico1["token"]).status_code == 403
    assert api("GET", "/api/admin/usuarios").status_code == 401


def test_el_listado_muestra_el_nombre_de_cada_perfil(token_admin):
    por_correo = {u["correo"]: u["nombre"] for u in api("GET", "/api/admin/usuarios", token=token_admin).json()}
    assert por_correo["medico1@labclinico.test"].startswith("Camila")
    assert por_correo["lab1@labclinico.test"].startswith("Sofia")
    assert por_correo["paciente1@labclinico.test"].startswith("Lucia")


def test_admin_crea_un_laboratorista_que_puede_iniciar_sesion(token_admin):
    d = _usuario("LABORATORISTA")
    r = api("POST", "/api/admin/usuarios", token=token_admin, json=d)
    assert r.status_code == 201, r.text
    sesion = login(d["correo"], d["password"])
    assert sesion.status_code == 200
    assert sesion.json()["usuario"]["rol"] == "LABORATORISTA"
    assert sesion.json()["usuario"]["id_laboratorista"] is not None
    assert "resultado:registrar" in sesion.json()["usuario"]["permisos"]


def test_admin_crea_un_medico_que_aparece_en_la_lista_de_medicos(token_admin, paciente):
    d = _usuario("MEDICO")
    assert api("POST", "/api/admin/usuarios", token=token_admin, json=d).status_code == 201
    sesion = login(d["correo"], d["password"]).json()["usuario"]
    assert sesion["id_medico"] is not None
    medicos = api("GET", "/api/medicos", token=paciente["token"]).json()
    assert sesion["id_medico"] in [m["id_medico"] for m in medicos]


def test_crear_usuario_valida_los_datos(token_admin):
    assert api("POST", "/api/admin/usuarios", token=token_admin, json=_usuario("PACIENTE")).status_code == 400
    assert api("POST", "/api/admin/usuarios", token=token_admin, json=_usuario("SUPERMAN")).status_code == 400
    assert api("POST", "/api/admin/usuarios", token=token_admin, json=_usuario("LABORATORISTA", password="corta")).status_code == 400
    assert api("POST", "/api/admin/usuarios", token=token_admin, json=_usuario("LABORATORISTA", correo="no-es-correo")).status_code == 400
    sin_registro = _usuario("MEDICO")
    del sin_registro["registro_profesional"]
    assert api("POST", "/api/admin/usuarios", token=token_admin, json=sin_registro).status_code == 400


def test_correo_repetido_es_409(token_admin):
    d = _usuario("LABORATORISTA")
    assert api("POST", "/api/admin/usuarios", token=token_admin, json=d).status_code == 201
    assert api("POST", "/api/admin/usuarios", token=token_admin, json=d).status_code == 409


def test_solo_el_administrador_crea_usuarios(paciente, medico1):
    d = _usuario("LABORATORISTA")
    assert api("POST", "/api/admin/usuarios", token=paciente["token"], json=d).status_code == 403
    assert api("POST", "/api/admin/usuarios", token=medico1["token"], json=d).status_code == 403


def test_desactivar_y_reactivar_un_usuario(token_admin):
    d = _usuario("LABORATORISTA")
    id_usuario = api("POST", "/api/admin/usuarios", token=token_admin, json=d).json()["id_usuario"]
    assert api("PUT", f"/api/admin/usuarios/{id_usuario}/activo", token=token_admin, json={"activo": False}).status_code == 200
    assert login(d["correo"], d["password"]).status_code == 401
    assert api("PUT", f"/api/admin/usuarios/{id_usuario}/activo", token=token_admin, json={"activo": True}).status_code == 200
    assert login(d["correo"], d["password"]).status_code == 200


def test_el_administrador_no_puede_desactivarse_a_si_mismo(token_admin):
    yo = api("GET", "/api/auth/yo", token=token_admin).json()["id_usuario"]
    r = api("PUT", f"/api/admin/usuarios/{yo}/activo", token=token_admin, json={"activo": False})
    assert r.status_code == 409


def test_activo_valida_y_usuario_inexistente(token_admin):
    assert api("PUT", "/api/admin/usuarios/99999999/activo", token=token_admin, json={"activo": False}).status_code == 404
    id_usuario = api("POST", "/api/admin/usuarios", token=token_admin, json=_usuario("LABORATORISTA")).json()["id_usuario"]
    assert api("PUT", f"/api/admin/usuarios/{id_usuario}/activo", token=token_admin, json={"activo": "si"}).status_code == 400


# ---------- catalogo de examenes ----------

def _examen(**cambios):
    d = {"codigo": "T" + "".join(random.choices(string.ascii_uppercase + string.digits, k=9)),
         "nombre": "Examen de prueba " + "".join(random.choices(string.digits, k=9)), "descripcion": "Solo para pruebas",
         "unidad": "mg/dL", "valor_referencia_min": 10, "valor_referencia_max": 20, "precio": 6.5}
    d.update(cambios)
    return d


def test_admin_crea_un_examen_y_aparece_en_el_catalogo_publico(token_admin):
    d = _examen()
    r = api("POST", "/api/examenes", token=token_admin, json=d)
    assert r.status_code == 201, r.text
    publico = api("GET", "/api/examenes").json()
    creado = next(e for e in publico if e["codigo"] == d["codigo"])
    assert creado["precio"] == 6.5 and creado["unidad"] == "mg/dL"


def test_crear_examen_valida_los_datos(token_admin):
    assert api("POST", "/api/examenes", token=token_admin, json=_examen(precio=-1)).status_code == 400
    assert api("POST", "/api/examenes", token=token_admin, json=_examen(valor_referencia_min=30)).status_code == 400
    assert api("POST", "/api/examenes", token=token_admin, json=_examen(codigo="")).status_code == 400
    assert api("POST", "/api/examenes", token=token_admin, json=_examen(nombre="")).status_code == 400


def test_codigo_o_nombre_repetido_es_409(token_admin):
    d = _examen()
    assert api("POST", "/api/examenes", token=token_admin, json=d).status_code == 201
    assert api("POST", "/api/examenes", token=token_admin, json=_examen(codigo=d["codigo"])).status_code == 409
    assert api("POST", "/api/examenes", token=token_admin, json=_examen(nombre=d["nombre"])).status_code == 409


def test_un_examen_sin_rango_es_valido_para_resultados_de_texto(token_admin):
    d = _examen(unidad=None, valor_referencia_min=None, valor_referencia_max=None)
    assert api("POST", "/api/examenes", token=token_admin, json=d).status_code == 201


def test_modificar_el_precio_no_cambia_el_de_reservas_anteriores(token_admin, paciente, medico1):
    from conftest import nueva_franja
    d = _examen(precio=5)
    id_examen = api("POST", "/api/examenes", token=token_admin, json=d).json()["id_tipo_examen"]
    franja = nueva_franja()
    r = api("POST", "/api/citas", token=paciente["token"],
            json={"id_franja": franja["id_franja"], "id_medico": medico1["id_medico"], "examenes": [id_examen]})
    assert r.status_code == 201 and r.json()["total"] == 5
    assert api("PUT", f"/api/examenes/{id_examen}", token=token_admin, json={**d, "precio": 9}).status_code == 200
    assert api("GET", "/api/citas/mias", token=paciente["token"]).json()[0]["total"] == 5   # precio congelado
    assert next(e for e in api("GET", "/api/examenes").json() if e["codigo"] == d["codigo"])["precio"] == 9


def test_desactivar_un_examen_lo_quita_del_catalogo_publico(token_admin):
    d = _examen()
    id_examen = api("POST", "/api/examenes", token=token_admin, json=d).json()["id_tipo_examen"]
    assert api("PUT", f"/api/examenes/{id_examen}", token=token_admin, json={**d, "activo": False}).status_code == 200
    assert d["codigo"] not in [e["codigo"] for e in api("GET", "/api/examenes").json()]
    assert d["codigo"] in [e["codigo"] for e in api("GET", "/api/admin/examenes", token=token_admin).json()]


def test_no_se_puede_reservar_un_examen_desactivado(token_admin, paciente, medico1):
    from conftest import nueva_franja
    d = _examen()
    id_examen = api("POST", "/api/examenes", token=token_admin, json=d).json()["id_tipo_examen"]
    api("PUT", f"/api/examenes/{id_examen}", token=token_admin, json={**d, "activo": False})
    r = api("POST", "/api/citas", token=paciente["token"],
            json={"id_franja": nueva_franja()["id_franja"], "id_medico": medico1["id_medico"], "examenes": [id_examen]})
    assert r.status_code == 400


def test_catalogo_exige_permiso_y_existencia(token_admin, paciente, medico1):
    assert api("POST", "/api/examenes", token=paciente["token"], json=_examen()).status_code == 403
    assert api("POST", "/api/examenes", token=medico1["token"], json=_examen()).status_code == 403
    assert api("POST", "/api/examenes", json=_examen()).status_code == 401
    assert api("PUT", "/api/examenes/99999999", token=token_admin, json=_examen()).status_code == 404
    assert api("GET", "/api/admin/examenes", token=paciente["token"]).status_code == 403
