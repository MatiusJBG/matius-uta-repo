"""Pruebas experimentales contra la plataforma DESPLEGADA en Azure (misma bateria que ejecutar.py).

Las "caidas" se provocan por SSH en las VMs:
  - API o VM: docker kill de los contenedores (equivale a que el proceso o la maquina dejen de responder).
  - Azure SQL: se bloquea el trafico saliente a los puertos 1433 y 11000-11999 con iptables (DOCKER-USER) en ambas VMs; las conexiones expiran
    como en una caida de red real y se quitan las reglas al terminar.
Uso:  LB_PUERTO=8090 .venv/bin/python loadtest/ejecutar_azure.py [--solo 1,2] [--rapido] [--sin-concurrencia]
Las claves (Stripe de prueba, Supabase, Atlas) se leen del .env a traves de `docker compose config` y no se imprimen.
"""
import asyncio
import argparse
import json
import os
import subprocess
import sys
import time
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
IP = os.environ.get("AZURE_IP", "20.206.88.114")
URL = os.environ.get("AZURE_URL", "https://lab-clinico-uta.duckdns.org")
CLAVE = RAIZ / "deploy" / "azure" / "clave_vm"
VM_DE = {"api1": 1, "api2": 1, "vm1": 1, "kafka": 1, "kafka-init": 1, "publicador1": 1, "consumidor-supabase1": 1,
         "consumidor-mongo1": 1, "notificador1": 1,
         "api3": 2, "api4": 2, "vm2": 2, "publicador2": 2, "consumidor-supabase2": 2, "consumidor-mongo2": 2, "notificador2": 2}
# Azure SQL, desde dentro de Azure, usa la politica "Redirect": se inicia sesion por 1433 pero las conexiones de trabajo se
# redirigen a los puertos 11000-11999 del nodo. Para simular una caida real hay que bloquear TODO ese rango, no solo el 1433.
BLOQUEO = "-p tcp -m multiport --dports 1433,11000:11999 -j DROP"

os.environ["API_URL"] = URL
sys.path.insert(0, str(Path(__file__).parent))


def _ssh(vm: int, comando: str, timeout: int = 240) -> subprocess.CompletedProcess:
    return subprocess.run(["ssh", "-i", str(CLAVE), "-p", f"220{vm}", "-o", "ConnectTimeout=15", "-o", "StrictHostKeyChecking=accept-new",
                           f"azureuser@{IP}", comando], capture_output=True, text=True, timeout=timeout)


def _dc(vm: int) -> str:
    return f"cd lab && docker compose -f docker-compose.azure.yml --profile vm{vm}"


def _sql(bloquear: bool) -> None:
    for vm in (1, 2):
        if bloquear:
            _ssh(vm, f"sudo iptables -C DOCKER-USER {BLOQUEO} 2>/dev/null || sudo iptables -I DOCKER-USER 1 {BLOQUEO}")
        else:
            _ssh(vm, f"while sudo iptables -C DOCKER-USER {BLOQUEO} 2>/dev/null; do sudo iptables -D DOCKER-USER {BLOQUEO}; done")


def compose_azure(*args: str, timeout: int = 180) -> subprocess.CompletedProcess:
    """Reemplaza al `docker compose` local de carga.py: traduce las ordenes a las VMs de Azure."""
    accion, servicios = args[0], [a for a in args[1:] if not a.startswith("-")]
    if accion in ("kill", "stop", "start") and "mssql" in servicios:
        _sql(bloquear=accion != "start")
        servicios = [s for s in servicios if s != "mssql"]
        if not servicios:
            return subprocess.CompletedProcess(args, 0, "", "")
    if accion == "start" and len(servicios) > 4:        # restaurar(): enciende todo lo que este detenido, en ambas VMs
        _sql(bloquear=False)
        for vm in (1, 2):
            _ssh(vm, f"{_dc(vm)} start", timeout)
        return subprocess.CompletedProcess(args, 0, "", "")
    if accion == "exec":                                   # exec -T api1 python -m ...
        resto = list(args[1:])
        servicio = next(a for a in resto if a in VM_DE)
        vm = VM_DE[servicio]
        return _ssh(vm, f"{_dc(vm)} " + " ".join(["exec"] + resto), timeout)
    ultimo = subprocess.CompletedProcess(args, 0, "", "")
    for vm in (1, 2):
        propios = [s for s in servicios if VM_DE.get(s) == vm]
        if propios:
            ultimo = _ssh(vm, f"{_dc(vm)} {accion} " + " ".join(propios), timeout)
    return ultimo


def _secretos() -> dict:
    cfg = json.loads(subprocess.run(["docker", "compose", "--profile", "azure", "config", "--format", "json"], cwd=RAIZ,
                                    capture_output=True, text=True, check=True).stdout)
    e = cfg["services"]["azure-sql-tools"]["environment"]
    sk = cfg["services"]["api1"]["environment"].get("STRIPE_SECRET_KEY", "")
    return {"dsn": e["SUPABASE_DSN_NUBE"], "mongo": e["MONGO_URI_NUBE"], "sk": sk}


if __name__ == "__main__":
    sec = _secretos()
    assert "pooler.supabase.com" in sec["dsn"] and "mongodb.net" in sec["mongo"] and sec["sk"].startswith("sk_test_")
    os.environ["LOAD_STRIPE_SK"] = sec["sk"]
    os.environ["LOAD_ESCALA_FRANJAS"] = os.environ.get("LOAD_ESCALA_FRANJAS", "0.5")
    os.environ["LOAD_ESPERA_BALANCEADOR"] = "25"
    os.environ["LOAD_TOPOLOGIA"] = ("Azure (Brasil Sur): cliente por Internet -> HTTPS -> Azure Load Balancer Standard (sonda /health) -> vm1, vm2 "
                                    "(D2s_v4, Nginx) -> api1..api4 (gunicorn 2 procesos x 4 hilos) -> Azure SQL (" + os.environ.get("AZURE_SQL_NIVEL", "S2") +
                                    "); copias en Supabase y MongoDB Atlas por Kafka (vm1)")
    import carga as C
    import ejecutar as E
    C.compose = compose_azure
    E.compose = compose_azure
    C.BASE = URL
    E.SUPABASE_DSN, E.MONGO_URI = sec["dsn"], sec["mongo"]

    def esperar_sano_azure(segundos: int = 150) -> bool:
        limite = time.time() + segundos
        import httpx
        while time.time() < limite:
            try:
                if httpx.get(f"{URL}/health/db", timeout=8).status_code == 200:
                    vistas = {httpx.get(f"{URL}/health", timeout=8).headers.get("X-Instance") for _ in range(60)}
                    if len(vistas - {None}) == 4:
                        return True
            except httpx.HTTPError:
                pass
            time.sleep(3)
        return False
    C.esperar_sano = E.esperar_sano = esperar_sano_azure
    E.experimento_concurrencia = lambda rapido: {}
    ap = argparse.ArgumentParser()
    ap.add_argument("--solo")
    ap.add_argument("--rapido", action="store_true")
    ap.add_argument("--sin-concurrencia", action="store_true", default=True)
    asyncio.run(E.principal(ap.parse_args()))
