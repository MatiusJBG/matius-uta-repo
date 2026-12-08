"""Cliente SOAP INDEPENDIENTE del laboratorio clinico (evidencia del consumo del servicio SOAP).

No comparte codigo con la plataforma: descubre las operaciones leyendo el WSDL con la libreria zeep.

Uso:
    pip install zeep requests
    SOAP_URL=http://127.0.0.1:8080 SOAP_CORREO=externo@labclinico.test SOAP_PASSWORD=... \
        python clientes/cliente_soap.py [SOL-000001] [AAAA-MM-DD]
Si no se define SOAP_PASSWORD, la pide por teclado.
"""
import datetime as dt
import getpass
import os
import sys

import requests
import zeep
from zeep.exceptions import Fault
from zeep.transports import Transport

url = os.environ.get("SOAP_URL", "http://127.0.0.1:8080").rstrip("/")
correo = os.environ.get("SOAP_CORREO", "externo@labclinico.test")
password = os.environ.get("SOAP_PASSWORD") or getpass.getpass(f"Contrasena de {correo}: ")
codigo = sys.argv[1] if len(sys.argv) > 1 else None
fecha = dt.date.fromisoformat(sys.argv[2]) if len(sys.argv) > 2 else dt.date.today() + dt.timedelta(days=1)

# 1) El sistema externo obtiene su token de sesion (REST)
r = requests.post(f"{url}/api/auth/login", json={"correo": correo, "password": password}, timeout=10)
r.raise_for_status()
sesion = requests.Session()
sesion.headers["Authorization"] = f"Bearer {r.json()['token']}"

# 2) Descubre el servicio leyendo el WSDL
cliente = zeep.Client(f"{url}/soap?wsdl", transport=Transport(session=sesion))
print("Operaciones publicadas en el WSDL:", sorted(cliente.service._binding._operations))

# 3) Consume ConsultarDisponibilidad
print(f"\nConsultarDisponibilidad({fecha}):")
franjas = cliente.service.ConsultarDisponibilidad(fecha=fecha)
franjas = franjas if isinstance(franjas, list) else (getattr(franjas, "franja", None) or [])
for f in franjas[:5]:
    print(f"  franja {f.idFranja}: {f.inicio} a {f.fin}")
print(f"  ({len(franjas)} franjas libres)")

# 4) Consume ConsultarResultados (si se indico un codigo de solicitud)
if codigo:
    print(f"\nConsultarResultados({codigo}):")
    try:
        res = cliente.service.ConsultarResultados(codigoSolicitud=codigo)
        print(f"  estado: {res.estado}, paciente: {res.pacienteCedula}")
        for x in res.resultado:
            marca = " FUERA DE RANGO" if x.fueraDeRango else ""
            print(f"  {x.examen}: {x.valorNumerico or x.valorTexto} {x.unidad or ''}{marca}")
    except Fault as falla:
        print("  Fault del servicio:", falla.message)
