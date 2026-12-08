import io

import pypdf

from conftest import api, flujo_con_resultados, nuevo_paciente, reservar_para


def _texto(contenido: bytes) -> str:
    texto = " ".join(p.extract_text() for p in pypdf.PdfReader(io.BytesIO(contenido)).pages)
    return " ".join(texto.split())   # los saltos de linea del PDF no cuentan


def test_paciente_descarga_su_informe_en_pdf(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    r = api("GET", f"/api/solicitudes/{sol['id_solicitud']}/informe.pdf", token=pac["token"])
    assert r.status_code == 200, r.text
    assert r.headers["Content-Type"] == "application/pdf"
    assert r.content.startswith(b"%PDF")
    assert "attachment" in r.headers["Content-Disposition"]
    texto = _texto(r.content)
    assert sol["codigo"] in texto
    assert "Glucosa en ayunas" in texto and "118" in texto
    assert "FUERA DE RANGO" in texto
    assert pac["apellidos"] in texto


def test_el_informe_incluye_observaciones_y_tratamiento(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    api("POST", f"/api/solicitudes/{sol['id_solicitud']}/observaciones", token=medico1["token"], json={"texto": "Repetir en 30 dias"})
    api("POST", f"/api/solicitudes/{sol['id_solicitud']}/tratamientos", token=medico1["token"],
        json={"diagnostico": "Glucosa alterada", "indicaciones": "Dieta y ejercicio", "fecha_inicio": "2026-12-01"})
    texto = _texto(api("GET", f"/api/solicitudes/{sol['id_solicitud']}/informe.pdf", token=medico1["token"]).content)
    assert "Repetir en 30 dias" in texto
    assert "Glucosa alterada" in texto


def test_sin_pago_el_paciente_no_puede_descargar(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=False)
    assert api("GET", f"/api/solicitudes/{sol['id_solicitud']}/informe.pdf", token=pac["token"]).status_code == 403


def test_el_medico_tratante_descarga_aun_sin_pago(medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=False)
    assert api("GET", f"/api/solicitudes/{sol['id_solicitud']}/informe.pdf", token=medico1["token"]).status_code == 200


def test_informe_ajeno_o_sin_permiso(medico1, medico2, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    url = f"/api/solicitudes/{sol['id_solicitud']}/informe.pdf"
    assert api("GET", url, token=nuevo_paciente()["token"]).status_code == 404
    assert api("GET", url, token=medico2["token"]).status_code == 404
    assert api("GET", url, token=lab["token"]).status_code == 403
    assert api("GET", url).status_code == 401


# ---------- reporte administrativo ----------

RANGO = "desde=2042-01-01&hasta=2090-12-31"


def _resumen(token_admin):
    r = api("GET", f"/api/reportes/administrativo?{RANGO}", token=token_admin)
    assert r.status_code == 200, r.text
    return r.json()


def test_reporte_administrativo_suma_citas_e_ingresos(token_admin, medico1, lab):
    antes = _resumen(token_admin)
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    despues = _resumen(token_admin)
    assert despues["total_citas"] == antes["total_citas"] + 1
    assert round(despues["ingresos_aprobados"] - antes["ingresos_aprobados"], 2) == sol["total"]
    assert despues["pagos_aprobados"] == antes["pagos_aprobados"] + 1
    assert sum(d["citas"] for d in despues["dias"]) == despues["total_citas"]


def test_reporte_cuenta_pagos_rechazados(token_admin, medico1):
    from conftest import pagar
    antes = _resumen(token_admin)
    pac = nuevo_paciente()
    sol = reservar_para(pac, medico1["id_medico"])
    pagar(pac, sol["id_solicitud"], "RECHAZADO")
    assert _resumen(token_admin)["pagos_rechazados"] == antes["pagos_rechazados"] + 1


def test_reporte_valida_fechas_y_permisos(token_admin, paciente, medico1):
    assert api("GET", "/api/reportes/administrativo?desde=ayer&hasta=hoy", token=token_admin).status_code == 400
    assert api("GET", "/api/reportes/administrativo?desde=2042-02-01&hasta=2042-01-01", token=token_admin).status_code == 400
    assert api("GET", "/api/reportes/administrativo", token=token_admin).status_code == 400
    assert api("GET", f"/api/reportes/administrativo?{RANGO}", token=paciente["token"]).status_code == 403
    assert api("GET", f"/api/reportes/administrativo?{RANGO}", token=medico1["token"]).status_code == 403
    assert api("GET", f"/api/reportes/administrativo?{RANGO}").status_code == 401


def test_reporte_administrativo_en_pdf(token_admin):
    r = api("GET", f"/api/reportes/administrativo.pdf?{RANGO}", token=token_admin)
    assert r.status_code == 200, r.text
    assert r.headers["Content-Type"] == "application/pdf"
    assert r.content.startswith(b"%PDF")
    assert "Resumen administrativo" in _texto(r.content)
