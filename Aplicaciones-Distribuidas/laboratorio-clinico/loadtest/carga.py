"""Generador de carga y estadisticas para las pruebas de la Fase X.

Usa httpx asincrono: N usuarios virtuales repiten una mezcla de operaciones durante un tiempo fijo y se
registra, por cada peticion, el instante, la latencia, el estado HTTP, la instancia que respondio
(cabecera X-Instance) y de donde salieron los datos (X-Fuente). Con eso se calculan tiempos de respuesta
(promedio y percentiles), peticiones exitosas, fallos y una serie por segundo para ver caidas y recuperacion.
"""
import asyncio
import datetime as dt
import os
import random
import subprocess
import time
from collections import Counter, defaultdict
from dataclasses import dataclass, field
from pathlib import Path

import httpx

RAIZ = Path(__file__).resolve().parent.parent
BASE = os.environ.get("API_URL", "http://127.0.0.1:8080")
CLAVE_SEMILLA = os.environ.get("LOAD_SEED_PASSWORD", "Lab2026!Prueba")   # contrasena de PRUEBA documentada en db/03
CLAVE_PACIENTE = "Carga2026!x"


# ------------------------------------------------------------------ control de la infraestructura local
def compose(*args: str, timeout: int = 180) -> subprocess.CompletedProcess:
    return subprocess.run(["docker", "compose", *args], cwd=RAIZ, capture_output=True, text=True, timeout=timeout)


def esperar_sano(segundos: int = 120) -> bool:
    """Espera a que las 4 APIs y la base respondan por el balanceador."""
    limite = time.time() + segundos
    while time.time() < limite:
        try:
            if httpx.get(f"{BASE}/health/db", timeout=5).status_code == 200:
                vistas = {httpx.get(f"{BASE}/health", timeout=5).headers.get("X-Instance") for _ in range(40)}
                if len(vistas - {None}) == 4:
                    return True
        except httpx.HTTPError:
            pass
        time.sleep(2)
    return False


# ------------------------------------------------------------------ contexto de datos de prueba
@dataclass
class Contexto:
    admin: str = ""
    lab: str = ""
    medico: str = ""
    externo: str = ""
    id_medico: int = 0
    ids_examenes: list[int] = field(default_factory=list)
    pacientes: list[dict] = field(default_factory=list)          # {token, correo}
    franjas: list[int] = field(default_factory=list)             # franjas libres para reservar durante la carga
    solicitudes_pagadas: list[dict] = field(default_factory=list)  # {id, codigo, token_paciente}
    _usadas: int = 0

    def franja_libre(self) -> int | None:
        if self._usadas >= len(self.franjas):
            return None
        self._usadas += 1
        return self.franjas[self._usadas - 1]


async def _login(c: httpx.AsyncClient, correo: str, clave: str) -> dict:
    r = await c.post("/api/auth/login", json={"correo": correo, "password": clave})
    r.raise_for_status()
    return r.json()


async def preparar(pacientes: int = 30, franjas: int = 600, pagadas: int = 8) -> Contexto:
    """Crea usuarios, franjas y solicitudes pagadas con resultados, todo por la API publica."""
    ctx = Contexto()
    async with httpx.AsyncClient(base_url=BASE, timeout=30, limits=httpx.Limits(max_connections=20)) as c:
        ctx.admin = (await _login(c, "admin@labclinico.test", CLAVE_SEMILLA))["token"]
        ctx.lab = (await _login(c, "lab1@labclinico.test", CLAVE_SEMILLA))["token"]
        m = await _login(c, "medico1@labclinico.test", CLAVE_SEMILLA)
        ctx.medico, ctx.id_medico = m["token"], m["usuario"]["id_medico"]
        ctx.externo = (await _login(c, "externo@labclinico.test", CLAVE_SEMILLA))["token"]
        ex = (await c.get("/api/examenes")).json()
        ctx.ids_examenes = [e["id_tipo_examen"] for e in ex if e["codigo"] in ("GLU", "COL")]

        sem = asyncio.Semaphore(6)    # el hash de contrasenas es costoso: se registran de a pocos

        async def paciente(i):
            async with sem:
                s = f"{random.randint(0, 10**8 - 1):08d}"
                datos = {"cedula": f"97{s}", "nombres": "Carga", "apellidos": f"Virtual {i}", "fecha_nacimiento": "1990-01-01",
                         "correo": f"carga{s}@labclinico.test", "password": CLAVE_PACIENTE}
                (await c.post("/api/auth/registro", json=datos)).raise_for_status()
                return {"token": (await _login(c, datos["correo"], CLAVE_PACIENTE))["token"], "correo": datos["correo"]}

        ctx.pacientes = list(await asyncio.gather(*[paciente(i) for i in range(pacientes)]))

        base = dt.datetime(2100, 1, 1) + dt.timedelta(days=random.randint(0, 40000))
        auth = {"Authorization": f"Bearer {ctx.admin}"}

        async def franja(i):
            async with sem:
                inicio = base + dt.timedelta(minutes=30 * i)
                r = await c.post("/api/franjas", json={"inicio": inicio.isoformat()}, headers=auth)
                return r.json()["id_franja"] if r.status_code == 201 else None

        ctx.franjas = [f for f in await asyncio.gather(*[franja(i) for i in range(franjas)]) if f]

        for i in range(pagadas):    # solicitudes pagadas con resultados: sirven para consultas y para la contingencia
            p = ctx.pacientes[i % len(ctx.pacientes)]
            ph = {"Authorization": f"Bearer {p['token']}"}
            f = ctx.franja_libre()
            r = await c.post("/api/citas", headers=ph, json={"id_franja": f, "id_medico": ctx.id_medico, "examenes": ctx.ids_examenes})
            r.raise_for_status()
            sol = r.json()
            pend = [s for s in (await c.get("/api/solicitudes/pendientes", headers={"Authorization": f"Bearer {ctx.lab}"})).json()
                    if s["id_solicitud"] == sol["id_solicitud"]][0]
            for e in pend["examenes"]:
                (await c.post("/api/resultados", headers={"Authorization": f"Bearer {ctx.lab}"},
                              json={"id_detalle": e["id_detalle"], "valor_numerico": 90})).raise_for_status()
            pago = (await c.post("/api/pagos", headers=ph, json={"id_solicitud": sol["id_solicitud"]})).json()
            await _aprobar_pago(c, ph, pago["id_pago"])
            ctx.solicitudes_pagadas.append({"id": sol["id_solicitud"], "codigo": sol["codigo"], "token": p["token"]})
    return ctx


async def _aprobar_pago(c: httpx.AsyncClient, ph: dict, id_pago: int) -> None:
    """Deja el pago APROBADO. Con la pasarela simulada usa /simular; con Stripe (LOAD_STRIPE_SK, clave sk_test_) confirma el
    intento con la tarjeta de prueba 4242 y deja que el servidor lo concilie consultando a Stripe."""
    sk = os.environ.get("LOAD_STRIPE_SK", "")
    if not sk:
        (await c.post(f"/api/pagos/{id_pago}/simular", headers=ph, json={"resultado": "APROBADO"})).raise_for_status()
        return
    assert sk.startswith("sk_test_"), "solo se admiten claves de prueba de Stripe"
    mios = (await c.get("/api/pagos/mios", headers=ph)).json()
    referencia = next(p["referencia_externa"] for p in mios if p["id_pago"] == id_pago)
    async with httpx.AsyncClient(timeout=30) as stripe:
        r = await stripe.post(f"https://api.stripe.com/v1/payment_intents/{referencia}/confirm", auth=(sk, ""),
                              data={"payment_method": "pm_card_visa"})
        r.raise_for_status()
    for _ in range(20):
        estado = (await c.get(f"/api/pagos/{id_pago}/estado", headers=ph)).json()["estado"]
        if estado == "APROBADO":
            return
        await asyncio.sleep(0.5)
    raise RuntimeError(f"el pago {id_pago} no quedo aprobado")


# ------------------------------------------------------------------ operaciones (mezcla de la carga)
def _auth(t):
    return {"Authorization": f"Bearer {t}"}


async def op_examenes(c, ctx):
    return await c.get("/api/examenes")


async def op_health(c, ctx):
    return await c.get("/health")


async def op_mis_citas(c, ctx):
    return await c.get("/api/citas/mias", headers=_auth(random.choice(ctx.pacientes)["token"]))


async def op_reservar(c, ctx):
    f = ctx.franja_libre()
    if f is None:
        return await c.get("/api/examenes")      # sin franjas libres: se hace una lectura
    return await c.post("/api/citas", headers=_auth(random.choice(ctx.pacientes)["token"]),
                        json={"id_franja": f, "id_medico": ctx.id_medico, "examenes": ctx.ids_examenes[:1]})


async def op_resultados(c, ctx):
    s = random.choice(ctx.solicitudes_pagadas)
    return await c.get(f"/api/solicitudes/{s['id']}/resultados", headers=_auth(s["token"]))


async def op_login(c, ctx):
    """Inicio de sesion: el hash scrypt de la contrasena consume CPU del servidor (~100 ms por peticion). Sirve para medir la
    capacidad de computo de las APIs sin que el cliente (que llega por Internet) sea el limite."""
    return await c.post("/api/auth/login", json={"correo": random.choice(ctx.pacientes)["correo"], "password": CLAVE_PACIENTE})


async def op_medico_solicitudes(c, ctx):
    return await c.get("/api/medico/solicitudes", headers=_auth(ctx.medico))


def _soap(cuerpo: str) -> str:
    return ('<soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/"><soap:Body>' + cuerpo + "</soap:Body></soap:Envelope>")


async def op_soap_disponibilidad(c, ctx):
    return await c.post("/soap", headers={**_auth(ctx.externo), "Content-Type": "text/xml"},
                        content=_soap('<ConsultarDisponibilidad xmlns="urn:laboratorio-clinico"><fecha>2100-01-01</fecha></ConsultarDisponibilidad>'))


async def op_soap_resultados(c, ctx):
    s = random.choice(ctx.solicitudes_pagadas)
    return await c.post("/soap", headers={**_auth(ctx.externo), "Content-Type": "text/xml"},
                        content=_soap(f'<ConsultarResultados xmlns="urn:laboratorio-clinico"><codigoSolicitud>{s["codigo"]}</codigoSolicitud></ConsultarResultados>'))


async def op_rest_disponibilidad(c, ctx):
    return await c.get("/api/franjas?fecha=2100-01-01", headers=_auth(random.choice(ctx.pacientes)["token"]))


MEZCLA_GENERAL = [(0.55, "GET /api/examenes", op_examenes), (0.25, "GET /api/citas/mias", op_mis_citas),
                  (0.10, "POST /api/citas", op_reservar), (0.10, "GET /health", op_health)]
MEZCLA_CPU = [(1.0, "POST /api/auth/login", op_login)]
MEZCLA_LECTURAS_CONTINGENCIA = [(0.4, "GET /api/citas/mias", op_mis_citas), (0.4, "GET /api/solicitudes/{id}/resultados", op_resultados),
                                (0.2, "GET /api/medico/solicitudes", op_medico_solicitudes)]


# ------------------------------------------------------------------ ejecucion y estadisticas
@dataclass
class Muestra:
    t: float            # segundos desde el inicio
    ms: float
    estado: int         # 0 = sin respuesta (conexion o tiempo agotado)
    op: str
    instancia: str | None
    fuente: str | None


async def ejecutar_carga(nombre: str, duracion: float, concurrencia: int, mezcla, ctx: Contexto, eventos=None) -> dict:
    """eventos: lista de (segundo, etiqueta, funcion_bloqueante). Se ejecutan en segundo plano durante la carga."""
    muestras: list[Muestra] = []
    marcas: list[dict] = []
    pesos = [m[0] for m in mezcla]
    limites = httpx.Limits(max_connections=concurrencia + 10, max_keepalive_connections=concurrencia)
    async with httpx.AsyncClient(base_url=BASE, timeout=httpx.Timeout(10, connect=5), limits=limites) as c:
        t0 = time.perf_counter()
        fin = t0 + duracion

        async def usuario():
            while time.perf_counter() < fin:
                _, etiqueta, fn = random.choices(mezcla, weights=pesos)[0]
                t = time.perf_counter()
                try:
                    r = await fn(c, ctx)
                    estado, inst, fuente = r.status_code, r.headers.get("X-Instance"), r.headers.get("X-Fuente")
                except Exception:   # noqa: BLE001 - conexion rechazada, tiempo agotado, etc.
                    estado, inst, fuente = 0, None, None
                muestras.append(Muestra(round(t - t0, 3), round((time.perf_counter() - t) * 1000, 2), estado, etiqueta, inst, fuente))

        async def evento(segundo, etiqueta, fn):
            await asyncio.sleep(max(0, t0 + segundo - time.perf_counter()))
            marcas.append({"t": round(time.perf_counter() - t0, 2), "evento": etiqueta})
            await asyncio.to_thread(fn)

        await asyncio.gather(*[usuario() for _ in range(concurrencia)], *[evento(*e) for e in (eventos or [])])
    return resumir(nombre, muestras, duracion, concurrencia, marcas)


def percentil(valores: list[float], p: float) -> float | None:
    if not valores:
        return None
    v = sorted(valores)
    return round(v[min(len(v) - 1, int(round(p / 100 * (len(v) - 1))))], 2)


def estadisticas_ms(valores: list[float]) -> dict:
    if not valores:
        return {"n": 0}
    return {"n": len(valores), "promedio": round(sum(valores) / len(valores), 2), "p50": percentil(valores, 50),
            "p90": percentil(valores, 90), "p95": percentil(valores, 95), "p99": percentil(valores, 99), "max": round(max(valores), 2)}


def resumir(nombre, muestras: list[Muestra], duracion, concurrencia, marcas) -> dict:
    exitosas = [m for m in muestras if 200 <= m.estado < 400]
    fallidas = [m for m in muestras if not (200 <= m.estado < 400)]
    por_op: dict[str, list[Muestra]] = defaultdict(list)
    for m in muestras:
        por_op[m.op].append(m)
    serie: dict[int, dict] = defaultdict(lambda: {"ok": 0, "fallo": 0, "ms": []})
    for m in muestras:
        s = serie[int(m.t)]
        if 200 <= m.estado < 400:
            s["ok"] += 1
            s["ms"].append(m.ms)
        else:
            s["fallo"] += 1
    return {
        "escenario": nombre, "duracion_s": duracion, "usuarios_concurrentes": concurrencia,
        "peticiones": len(muestras), "exitosas": len(exitosas), "fallidas": len(fallidas),
        "porcentaje_exito": round(100 * len(exitosas) / len(muestras), 2) if muestras else None,
        "peticiones_por_segundo": round(len(muestras) / duracion, 1),
        "latencia_ms_exitosas": estadisticas_ms([m.ms for m in exitosas]),
        "estados_http": dict(Counter(m.estado for m in muestras)),
        "por_operacion": {op: {"peticiones": len(ms), "exitosas": sum(200 <= m.estado < 400 for m in ms),
                               "latencia_ms": estadisticas_ms([m.ms for m in ms if 200 <= m.estado < 400])} for op, ms in por_op.items()},
        "por_instancia": dict(Counter(m.instancia for m in muestras if m.instancia)),
        "por_fuente": dict(Counter(m.fuente for m in muestras if m.fuente)),
        "marcas": marcas,
        "serie_por_segundo": [{"s": s, "ok": v["ok"], "fallo": v["fallo"],
                               "ms_promedio": round(sum(v["ms"]) / len(v["ms"]), 1) if v["ms"] else None}
                              for s, v in sorted(serie.items())],
        "_muestras": [(m.t, m.ms, m.estado, m.op, m.instancia, m.fuente) for m in muestras],   # para analisis; se quita al guardar
    }
