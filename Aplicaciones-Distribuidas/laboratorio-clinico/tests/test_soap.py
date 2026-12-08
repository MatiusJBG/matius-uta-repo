"""Servicio SOAP consumido por un cliente INDEPENDIENTE (zeep): descubre las operaciones leyendo el WSDL,
sin conocer nuestro codigo."""
import datetime as dt

import pytest
import requests
import zeep
from zeep.exceptions import Fault, TransportError
from zeep.transports import Transport

from conftest import BASE_URL, SEED_PASSWORD, api, flujo_con_resultados, login, nueva_franja, nuevo_paciente, reservar_para

WSDL = f"{BASE_URL}/soap?wsdl"


def cliente(token):
    sesion = requests.Session()
    if token:
        sesion.headers["Authorization"] = f"Bearer {token}"
    return zeep.Client(WSDL, transport=Transport(session=sesion))


@pytest.fixture(scope="session")
def externo():
    r = login("externo@labclinico.test", SEED_PASSWORD)
    assert r.status_code == 200, r.text
    return r.json()["token"]


def test_el_wsdl_es_publico_y_describe_las_dos_operaciones():
    r = requests.get(WSDL, timeout=10)
    assert r.status_code == 200
    assert "xml" in r.headers["Content-Type"]
    assert "ConsultarResultados" in r.text and "ConsultarDisponibilidad" in r.text
    # la direccion del servicio apunta al mismo host por el que se pidio el WSDL
    assert BASE_URL.split("//")[1] in r.text


def test_un_cliente_independiente_descubre_las_operaciones():
    operaciones = set(cliente(None).service._binding._operations)
    assert operaciones == {"ConsultarResultados", "ConsultarDisponibilidad"}


def _franjas(respuesta):
    """zeep devuelve directamente la lista cuando la respuesta solo contiene el elemento repetido."""
    lista = respuesta if isinstance(respuesta, list) else getattr(respuesta, "franja", None)
    return lista or []


def test_consultar_disponibilidad(externo):
    franja = nueva_franja()
    fecha = dt.date.fromisoformat(franja["inicio"][:10])
    r = cliente(externo).service.ConsultarDisponibilidad(fecha=fecha)
    assert franja["id_franja"] in [f.idFranja for f in _franjas(r)]


def test_una_franja_reservada_no_aparece_como_disponible(externo, medico1):
    pac = nuevo_paciente()
    sol = reservar_para(pac, medico1["id_medico"])
    cita = api("GET", f"/api/citas/{sol['id_cita']}", token=_admin()).json()
    franja_reservada = cita["id_franja"]
    fecha = dt.date.fromisoformat(cita["inicio"][:10])
    libres = cliente(externo).service.ConsultarDisponibilidad(fecha=fecha)
    assert franja_reservada not in [f.idFranja for f in _franjas(libres)]


def _admin():
    return login("admin@labclinico.test", SEED_PASSWORD).json()["token"]


def test_consultar_resultados_de_una_solicitud_pagada(externo, medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=True)
    r = cliente(externo).service.ConsultarResultados(codigoSolicitud=sol["codigo"])
    assert r.codigoSolicitud == sol["codigo"]
    assert r.estado == "RESULTADOS_LISTOS"
    glucosa = next(x for x in r.resultado if x.examen == "Glucosa en ayunas")
    assert float(glucosa.valorNumerico) == 118
    assert glucosa.unidad == "mg/dL"
    assert glucosa.fueraDeRango is True


def test_resultados_sin_pago_se_niegan_con_un_fault(externo, medico1, lab):
    pac, sol = flujo_con_resultados(lab, medico1["id_medico"], pagado=False)
    with pytest.raises(Fault) as e:
        cliente(externo).service.ConsultarResultados(codigoSolicitud=sol["codigo"])
    assert "pago" in e.value.message.lower()


def test_solicitud_inexistente_da_un_fault(externo):
    with pytest.raises(Fault) as e:
        cliente(externo).service.ConsultarResultados(codigoSolicitud="SOL-999999")
    assert "no existe" in e.value.message.lower()


SOBRE = ('<soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/"><soap:Body>'
         '<ConsultarDisponibilidad xmlns="urn:laboratorio-clinico"><fecha>2042-01-01</fecha>'
         '</ConsultarDisponibilidad></soap:Body></soap:Envelope>')


def _post(token):
    cabeceras = {"Content-Type": "text/xml"}
    if token:
        cabeceras["Authorization"] = f"Bearer {token}"
    return requests.post(f"{BASE_URL}/soap", data=SOBRE, headers=cabeceras, timeout=10)


def test_sin_token_responde_401_con_un_fault():
    r = _post(None)
    assert r.status_code == 401
    assert "Fault" in r.text
    with pytest.raises(Fault):          # un cliente SOAP lo ve como un Fault, no como un error opaco
        cliente(None).service.ConsultarDisponibilidad(fecha=dt.date(2042, 1, 1))


def test_un_paciente_no_puede_usar_el_servicio_soap(paciente):
    r = _post(paciente["token"])
    assert r.status_code == 403
    assert "Fault" in r.text


def test_se_rechazan_entidades_externas_xml(externo):
    ataque = ('<?xml version="1.0"?><!DOCTYPE e [<!ENTITY x SYSTEM "file:///etc/passwd">]>'
              '<soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/"><soap:Body>'
              '<ConsultarResultados xmlns="urn:laboratorio-clinico"><codigoSolicitud>&x;</codigoSolicitud>'
              '</ConsultarResultados></soap:Body></soap:Envelope>')
    r = requests.post(f"{BASE_URL}/soap", data=ataque, headers={"Authorization": f"Bearer {externo}",
                      "Content-Type": "text/xml"}, timeout=10)
    assert r.status_code in (400, 500)
    assert "root:" not in r.text


def test_un_xml_mal_formado_da_un_fault_y_no_un_error_interno(externo):
    r = requests.post(f"{BASE_URL}/soap", data="<esto no es xml", headers={"Authorization": f"Bearer {externo}",
                      "Content-Type": "text/xml"}, timeout=10)
    assert r.status_code == 400
    assert "Fault" in r.text
