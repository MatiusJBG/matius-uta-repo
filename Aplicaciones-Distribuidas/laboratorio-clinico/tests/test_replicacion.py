"""Replicacion automatica Azure SQL -> Supabase (Postgres) y MongoDB Atlas. Es asincrona: se espera a que el
replicador procese la cola. Las bases de destino se consultan directamente (en local, contenedores)."""
import time

from conftest import (api, datos_registro, esperar, flujo_con_resultados, login, mongo_db, nuevo_paciente, pg_todos,
                      pg_uno, reservar_para)

TABLAS_REPLICADAS = ["paciente", "medico", "tipo_examen", "franja", "cita", "solicitud", "detalle_solicitud",
                     "resultado", "observacion", "tratamiento", "pago"]


def _doc(id_solicitud):
    return esperar(lambda: mongo_db().solicitudes.find_one({"_id": id_solicitud}))


def test_la_reserva_se_replica_a_supabase_y_a_mongo(medico1):
    pac = nuevo_paciente()
    sol = reservar_para(pac, medico1["id_medico"], ("GLU", "COL"))
    fila = esperar(lambda: pg_uno(
        "SELECT s.codigo, s.total, c.estado FROM solicitud s JOIN cita c ON c.id_cita = s.id_cita "
        "WHERE s.id_solicitud = %s", (sol["id_solicitud"],)))
    assert fila["codigo"] == sol["codigo"]
    assert float(fila["total"]) == sol["total"]
    assert fila["estado"] == "CONFIRMADA"
    doc = _doc(sol["id_solicitud"])
    assert doc["codigo"] == sol["codigo"]
    assert doc["cita"]["estado"] == "CONFIRMADA"
    assert sorted(e["codigo"] for e in doc["examenes"]) == ["COL", "GLU"]


def test_resultados_y_pago_se_replican(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    esperar(lambda: pg_uno("SELECT COUNT(*) AS n FROM resultado r JOIN detalle_solicitud d ON d.id_detalle = r.id_detalle "
                           "WHERE d.id_solicitud = %s HAVING COUNT(*) = 2", (sol["id_solicitud"],)))
    esperar(lambda: pg_uno("SELECT 1 AS ok FROM pago WHERE id_solicitud = %s AND estado = 'APROBADO'",
                           (sol["id_solicitud"],)))
    doc = esperar(lambda: (d := mongo_db().solicitudes.find_one({"_id": sol["id_solicitud"]}))
                  and d["estado"] == "RESULTADOS_LISTOS" and d["pagos"] and d["pagos"][0]["estado"] == "APROBADO" and d)
    glucosa = next(e for e in doc["examenes"] if e["codigo"] == "GLU")
    assert glucosa["resultado"]["valor_numerico"] == 118
    assert glucosa["resultado"]["fuera_de_rango"] is True


def test_cancelar_se_replica(medico1):
    pac = nuevo_paciente()
    sol = reservar_para(pac, medico1["id_medico"])
    assert api("POST", f"/api/citas/{sol['id_cita']}/cancelar", token=pac["token"]).status_code == 200
    esperar(lambda: pg_uno("SELECT 1 AS ok FROM cita WHERE id_cita = %s AND estado = 'CANCELADA'", (sol["id_cita"],)))
    esperar(lambda: (d := mongo_db().solicitudes.find_one({"_id": sol["id_solicitud"]})) and d["cita"]["estado"] == "CANCELADA")


def test_no_se_replican_credenciales_ni_tablas_de_seguridad():
    tablas = {f["table_name"] for f in pg_todos("SELECT table_name FROM information_schema.tables WHERE table_schema = 'public'")}
    assert not ({"usuario", "rol", "permiso", "rol_permiso", "notificacion"} & tablas)
    columnas = pg_todos("SELECT column_name FROM information_schema.columns WHERE table_schema = 'public'")
    assert not [c for c in columnas if "password" in c["column_name"] or "hash" in c["column_name"]]
    assert "referencia_externa" not in {c["column_name"] for c in columnas}
    for doc in list(mongo_db().solicitudes.find().limit(20)) + list(mongo_db().auditoria.find().limit(50)):
        assert "password" not in str(doc).lower()


def test_la_auditoria_llega_a_mongo_sin_contrasenas():
    datos = datos_registro()
    assert api("POST", "/api/auth/registro", json=datos).status_code == 201
    assert login(datos["correo"], datos["password"]).status_code == 200
    assert login(datos["correo"], "contrasena-equivocada").status_code == 401

    def eventos(accion):
        return [d for d in mongo_db().auditoria.find({"accion": accion}) if datos["correo"] in str(d.get("detalle"))]

    esperar(lambda: eventos("REGISTRO"))
    esperar(lambda: eventos("LOGIN_OK"))
    fallido = esperar(lambda: eventos("LOGIN_FALLIDO"))[0]
    assert fallido["id_usuario"] is None
    assert datos["password"] not in str(list(mongo_db().auditoria.find({"detalle": {"$regex": datos["correo"]}})))


def test_la_auditoria_registra_quien_hizo_cada_accion(medico1):
    pac = nuevo_paciente()
    sol = reservar_para(pac, medico1["id_medico"])
    ev = esperar(lambda: mongo_db().auditoria.find_one({"accion": "CITA_RESERVADA", "id_entidad": sol["id_cita"]}))
    assert ev["rol"] == "PACIENTE"
    assert ev["id_usuario"] is not None
    assert ev["entidad"] == "cita"


def test_estado_de_la_replicacion_exige_permiso(paciente, medico1):
    assert api("GET", "/api/admin/replicacion").status_code == 401
    assert api("GET", "/api/admin/replicacion", token=paciente["token"]).status_code == 403
    assert api("GET", "/api/admin/replicacion", token=medico1["token"]).status_code == 403


def test_las_tres_bases_quedan_consistentes(token_admin, medico1, lab):
    flujo_con_resultados(lab, medico1["id_medico"], pagado=True)    # genera actividad reciente

    def estado():
        r = api("GET", "/api/admin/replicacion", token=token_admin)
        assert r.status_code == 200, r.text
        return r.json()

    inicial = estado()
    assert set(inicial["cola"]) >= {"PENDIENTE", "PROCESANDO", "PUBLICADO", "OK", "ERROR"}
    final = esperar(lambda: (e := estado()) and e["cola"]["PENDIENTE"] + e["cola"]["PROCESANDO"] + e["cola"]["PUBLICADO"] == 0 and e, segundos=40)
    assert final["cola"]["ERROR"] == 0
    for tabla in TABLAS_REPLICADAS:
        assert final["tablas"][tabla]["azure_sql"] == final["tablas"][tabla]["supabase"], tabla
    assert final["mongo"]["solicitudes"] == final["tablas"]["solicitud"]["azure_sql"]
    assert final["consistente"] is True
