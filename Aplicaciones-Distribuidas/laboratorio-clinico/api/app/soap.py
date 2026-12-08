"""Servicio SOAP 1.1 (XML + WSDL) para interoperabilidad con sistemas externos.

Operaciones de solo lectura: ConsultarResultados y ConsultarDisponibilidad. Estilo document/literal.
Se autentica con el mismo token JWT (cabecera Authorization: Bearer ...) y exige el permiso soap:consultar.
El XML de entrada se procesa con defusedxml: se rechazan DOCTYPE y entidades (XXE, "billion laughs").
"""
import datetime as dt
import os
import xml.etree.ElementTree as ET

from defusedxml import ElementTree as SafeET
from defusedxml.common import DefusedXmlException
from flask import Blueprint, Response, request

from .auditoria import auditar
from .errors import ApiError
from .fuente import leer
from .security import _claims_de_la_peticion

bp = Blueprint("soap", __name__)

NS = "urn:laboratorio-clinico"
ENV = "http://schemas.xmlsoap.org/soap/envelope/"
ET.register_namespace("soap", ENV)
ET.register_namespace("lab", NS)


def _wsdl(url: str) -> str:
    def elemento(nombre, campos):
        return f'<xsd:element name="{nombre}"><xsd:complexType><xsd:sequence>{campos}</xsd:sequence></xsd:complexType></xsd:element>'

    resultado = ('<xsd:element name="resultado" minOccurs="0" maxOccurs="unbounded"><xsd:complexType><xsd:sequence>'
                 '<xsd:element name="examen" type="xsd:string"/>'
                 '<xsd:element name="valorNumerico" type="xsd:decimal" minOccurs="0"/>'
                 '<xsd:element name="valorTexto" type="xsd:string" minOccurs="0"/>'
                 '<xsd:element name="unidad" type="xsd:string" minOccurs="0"/>'
                 '<xsd:element name="valorReferenciaMin" type="xsd:decimal" minOccurs="0"/>'
                 '<xsd:element name="valorReferenciaMax" type="xsd:decimal" minOccurs="0"/>'
                 '<xsd:element name="fueraDeRango" type="xsd:boolean" minOccurs="0"/>'
                 '</xsd:sequence></xsd:complexType></xsd:element>')
    franja = ('<xsd:element name="franja" minOccurs="0" maxOccurs="unbounded"><xsd:complexType><xsd:sequence>'
              '<xsd:element name="idFranja" type="xsd:int"/><xsd:element name="inicio" type="xsd:dateTime"/>'
              '<xsd:element name="fin" type="xsd:dateTime"/></xsd:sequence></xsd:complexType></xsd:element>')
    tipos = (elemento("ConsultarDisponibilidad", '<xsd:element name="fecha" type="xsd:date"/>')
             + elemento("ConsultarDisponibilidadResponse", franja)
             + elemento("ConsultarResultados", '<xsd:element name="codigoSolicitud" type="xsd:string"/>')
             + elemento("ConsultarResultadosResponse",
                        '<xsd:element name="codigoSolicitud" type="xsd:string"/>'
                        '<xsd:element name="estado" type="xsd:string"/>'
                        '<xsd:element name="pacienteCedula" type="xsd:string"/>' + resultado))
    mensajes = "".join(
        f'<message name="{op}{lado}"><part name="parameters" element="tns:{op}{"Response" if lado == "Out" else ""}"/></message>'
        for op in ("ConsultarDisponibilidad", "ConsultarResultados") for lado in ("In", "Out"))
    operaciones = "".join(
        f'<operation name="{op}"><documentation>{doc}</documentation><input message="tns:{op}In"/><output message="tns:{op}Out"/></operation>'
        for op, doc in (("ConsultarDisponibilidad", "Franjas libres de una fecha."),
                        ("ConsultarResultados", "Resultados liberados de una solicitud (requiere pago aprobado).")))
    enlace = "".join(
        f'<operation name="{op}"><soap:operation soapAction="{NS}/{op}"/><input><soap:body use="literal"/></input>'
        f'<output><soap:body use="literal"/></output></operation>'
        for op in ("ConsultarDisponibilidad", "ConsultarResultados"))
    return (
        '<?xml version="1.0" encoding="UTF-8"?>'
        f'<definitions name="LaboratorioClinico" targetNamespace="{NS}" xmlns:tns="{NS}" '
        'xmlns="http://schemas.xmlsoap.org/wsdl/" xmlns:soap="http://schemas.xmlsoap.org/wsdl/soap/" '
        'xmlns:xsd="http://www.w3.org/2001/XMLSchema">'
        f'<types><xsd:schema targetNamespace="{NS}" elementFormDefault="qualified">{tipos}</xsd:schema></types>'
        f'{mensajes}<portType name="LaboratorioPort">{operaciones}</portType>'
        f'<binding name="LaboratorioBinding" type="tns:LaboratorioPort"><soap:binding style="document" '
        f'transport="http://schemas.xmlsoap.org/soap/http"/>{enlace}</binding>'
        f'<service name="LaboratorioService"><port name="LaboratorioPort" binding="tns:LaboratorioBinding">'
        f'<soap:address location="{url}"/></port></service></definitions>')


def _url_del_servicio() -> str:
    base = os.environ.get("PUBLIC_URL") or request.host_url
    return base.rstrip("/") + "/soap"


def _envelope(cuerpo: ET.Element) -> bytes:
    env = ET.Element(f"{{{ENV}}}Envelope")
    ET.SubElement(env, f"{{{ENV}}}Body").append(cuerpo)
    return ET.tostring(env, encoding="utf-8", xml_declaration=True)


def _fault(codigo: str, mensaje: str, http: int) -> Response:
    falla = ET.Element(f"{{{ENV}}}Fault")
    ET.SubElement(falla, "faultcode").text = f"soap:{codigo}"
    ET.SubElement(falla, "faultstring").text = mensaje
    return Response(_envelope(falla), status=http, mimetype="text/xml")


def _hijo(padre: ET.Element, nombre: str, texto) -> ET.Element:
    e = ET.SubElement(padre, f"{{{NS}}}{nombre}")
    e.text = str(texto)
    return e


class Falla(Exception):
    def __init__(self, codigo, mensaje, http=500):
        self.codigo, self.mensaje, self.http = codigo, mensaje, http


def _local(etiqueta: str) -> str:
    return etiqueta.rsplit("}", 1)[-1]


def _consultar_disponibilidad(entrada: ET.Element) -> ET.Element:
    texto = next((e.text for e in entrada if _local(e.tag) == "fecha"), None)
    try:
        fecha = dt.date.fromisoformat((texto or "").strip())
    except ValueError:
        raise Falla("Client", "La fecha debe tener el formato AAAA-MM-DD.")
    filas = leer(
        "SELECT f.id_franja, f.inicio, f.fin FROM dbo.franja f WHERE f.activa = 1 AND CAST(f.inicio AS DATE) = ? "
        "AND f.inicio > DATEADD(HOUR, -5, SYSUTCDATETIME()) "
        "AND NOT EXISTS (SELECT 1 FROM dbo.cita c WHERE c.id_franja = f.id_franja AND c.estado <> 'CANCELADA') "
        "ORDER BY f.inicio", (fecha,))
    resp = ET.Element(f"{{{NS}}}ConsultarDisponibilidadResponse")
    for f in filas:
        e = ET.SubElement(resp, f"{{{NS}}}franja")
        _hijo(e, "idFranja", f["id_franja"])
        _hijo(e, "inicio", f["inicio"])
        _hijo(e, "fin", f["fin"])
    return resp


def _consultar_resultados(entrada: ET.Element) -> ET.Element:
    codigo = (next((e.text for e in entrada if _local(e.tag) == "codigoSolicitud"), "") or "").strip()
    if not codigo or len(codigo) > 20:
        raise Falla("Client", "Indique el codigoSolicitud.")
    cab = leer(
        "SELECT s.id_solicitud, s.codigo, s.estado, p.cedula, "
        "CASE WHEN EXISTS (SELECT 1 FROM dbo.pago pg WHERE pg.id_solicitud = s.id_solicitud AND pg.estado = 'APROBADO') "
        "THEN 1 ELSE 0 END AS pagada FROM dbo.solicitud s JOIN dbo.cita c ON c.id_cita = s.id_cita "
        "JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE s.codigo = ?", (codigo,))
    if not cab:
        raise Falla("Client", f"La solicitud {codigo} no existe.")
    if not cab[0]["pagada"]:
        raise Falla("Client", "Los resultados se liberan cuando el pago este aprobado.")
    filas = leer(
        "SELECT te.nombre AS examen, te.unidad, te.valor_referencia_min, te.valor_referencia_max, r.valor_numerico, "
        "r.valor_texto, r.fuera_de_rango FROM dbo.detalle_solicitud d "
        "JOIN dbo.tipo_examen te ON te.id_tipo_examen = d.id_tipo_examen JOIN dbo.resultado r ON r.id_detalle = d.id_detalle "
        "WHERE d.id_solicitud = ? ORDER BY te.nombre", (cab[0]["id_solicitud"],))
    resp = ET.Element(f"{{{NS}}}ConsultarResultadosResponse")
    _hijo(resp, "codigoSolicitud", cab[0]["codigo"])
    _hijo(resp, "estado", cab[0]["estado"])
    _hijo(resp, "pacienteCedula", cab[0]["cedula"])
    for f in filas:
        e = ET.SubElement(resp, f"{{{NS}}}resultado")
        _hijo(e, "examen", f["examen"])
        for campo, clave in (("valorNumerico", "valor_numerico"), ("valorTexto", "valor_texto"), ("unidad", "unidad"),
                             ("valorReferenciaMin", "valor_referencia_min"), ("valorReferenciaMax", "valor_referencia_max")):
            if f[clave] is not None:
                _hijo(e, campo, f[clave])
        if f["fuera_de_rango"] is not None:
            _hijo(e, "fueraDeRango", "true" if f["fuera_de_rango"] else "false")
    return resp


OPERACIONES = {"ConsultarDisponibilidad": _consultar_disponibilidad, "ConsultarResultados": _consultar_resultados}


@bp.get("/soap")
def descripcion():
    if "wsdl" not in request.args:
        return Response("Servicio SOAP del laboratorio clinico. Contrato: /soap?wsdl", mimetype="text/plain")
    return Response(_wsdl(_url_del_servicio()), mimetype="text/xml")


@bp.post("/soap")
def invocar():
    try:
        claims = _claims_de_la_peticion()
    except ApiError as exc:
        return _fault("Client", exc.mensaje, 401)
    if "soap:consultar" not in claims.get("permisos", []):
        return _fault("Client", "No tiene permiso para usar este servicio.", 403)
    try:
        raiz = SafeET.fromstring(request.get_data(), forbid_dtd=True)
    except (SafeET.ParseError, DefusedXmlException):
        return _fault("Client", "El mensaje no es un XML valido (no se admiten DOCTYPE ni entidades).", 400)
    cuerpo = next((e for e in raiz if _local(e.tag) == "Body"), None)
    entrada = next(iter(cuerpo), None) if cuerpo is not None else None
    if entrada is None or _local(entrada.tag) not in OPERACIONES:
        return _fault("Client", "Operacion desconocida. Consulte el WSDL.", 400)
    operacion = _local(entrada.tag)
    try:
        respuesta = OPERACIONES[operacion](entrada)
    except Falla as f:
        return _fault(f.codigo, f.mensaje, f.http)
    except ApiError as exc:
        return _fault("Server", exc.mensaje, exc.status)
    auditar("SOAP_" + operacion.upper(), None, None, None, usuario=claims)
    return Response(_envelope(respuesta), mimetype="text/xml")
