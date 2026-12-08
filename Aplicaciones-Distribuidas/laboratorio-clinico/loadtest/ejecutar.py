"""Pruebas experimentales de la Fase X (escenarios 1 a 10 del enunciado) mas el experimento de concurrencia de la Fase VI.

Uso:
  .venv/bin/python loadtest/ejecutar.py                 # todo
  .venv/bin/python loadtest/ejecutar.py --solo 4,5,6    # solo algunos escenarios
  .venv/bin/python loadtest/ejecutar.py --rapido        # duraciones cortas (comprobar que funciona)

Detiene y vuelve a encender contenedores del docker compose local para simular fallos. Guarda los resultados en
evidencias/pruebas/<fecha-hora>/ (JSON, resumen en Markdown y graficos).
"""
import argparse
import asyncio
import base64
import json
import os
import platform
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path

import httpx

sys.path.insert(0, str(Path(__file__).parent))
import carga as C  # noqa: E402
from carga import RAIZ, compose, ejecutar_carga, esperar_sano, preparar  # noqa: E402

SUPABASE_DSN = os.environ.get("TEST_SUPABASE_DSN", "postgresql://postgres:supabase_local_dev@127.0.0.1:5434/postgres")
MONGO_URI = os.environ.get("TEST_MONGO_URI", "mongodb://127.0.0.1:27018")
TODOS = ["api1", "api2", "api3", "api4", "vm1", "vm2", "mssql", "supabase", "atlas", "kafka", "publicador1", "publicador2", "consumidor-supabase1", "consumidor-supabase2", "consumidor-mongo1", "consumidor-mongo2", "notificador1", "notificador2"]


def restaurar():
    compose("start", *TODOS)
    esperar_sano(150)


def sin_muestras(r: dict) -> dict:
    return {k: v for k, v in r.items() if k != "_muestras"}


async def reponer_franjas(ctx, n=1500):
    """Crea franjas nuevas para que cada escenario tenga su propio cupo de reservas."""
    n = max(50, int(n * float(os.environ.get("LOAD_ESCALA_FRANJAS", "1"))))
    import datetime as dt
    import random
    base = dt.datetime(2100, 1, 1) + dt.timedelta(days=random.randint(0, 40000))
    sem = asyncio.Semaphore(8)
    async with httpx.AsyncClient(base_url=C.BASE, timeout=30, limits=httpx.Limits(max_connections=20)) as c:
        async def una(i):
            async with sem:
                r = await c.post("/api/franjas", json={"inicio": (base + dt.timedelta(minutes=30 * i)).isoformat()},
                                 headers={"Authorization": f"Bearer {ctx.admin}"})
                return r.json()["id_franja"] if r.status_code == 201 else None
        ctx.franjas = [f for f in await asyncio.gather(*[una(i) for i in range(n)]) if f]
    ctx._usadas = 0
    esperar_replicacion(ctx, 120)     # la preparacion genera cambios: se deja que se repliquen antes de medir


def esperar_replicacion(ctx, segundos=60) -> bool:
    limite = time.time() + segundos
    while time.time() < limite:
        try:
            r = httpx.get(f"{C.BASE}/api/admin/replicacion", headers={"Authorization": f"Bearer {ctx.admin}"}, timeout=10)
            if r.status_code == 200 and sum(r.json()["cola"][k] for k in ("PENDIENTE", "PROCESANDO", "PUBLICADO")) == 0:
                return True
        except httpx.HTTPError:
            pass
        time.sleep(1)
    return False


def ventana(muestras, t_ini, t_fin):
    return [m for m in muestras if t_ini <= m[0] < t_fin]


# ============================================================ escenarios
def _mezcla_12():
    """LOAD_MEZCLA=cpu usa solo inicios de sesion (intensivo en CPU del servidor); por defecto, la mezcla general."""
    return C.MEZCLA_CPU if os.environ.get("LOAD_MEZCLA") == "cpu" else C.MEZCLA_GENERAL


def _sufijo_mezcla() -> str:
    return " (carga intensiva en CPU: inicios de sesion)" if os.environ.get("LOAD_MEZCLA") == "cpu" else ""


async def esc1_una_api(ctx, d):
    await reponer_franjas(ctx)
    compose("stop", "api2", "api3", "api4")
    time.sleep(float(os.environ.get("LOAD_ESPERA_BALANCEADOR", "3")))    # en Azure: la sonda tarda ~10 s en sacar de rotacion a una VM
    try:
        return await ejecutar_carga("1. Una sola API" + _sufijo_mezcla(), d, int(os.environ.get("LOAD_USUARIOS_12", "40")), _mezcla_12(), ctx)
    finally:
        restaurar()


async def esc2_cuatro_apis(ctx, d):
    restaurar()
    await reponer_franjas(ctx)
    return await ejecutar_carga("2. Cuatro APIs" + _sufijo_mezcla(), d, int(os.environ.get("LOAD_USUARIOS_12", "40")), _mezcla_12(), ctx)


async def esc3_concurrentes(ctx, d):
    niveles = []
    for n in (10, 25, 50, 100, 200):
        await reponer_franjas(ctx, 900)
        r = await ejecutar_carga(f"3. {n} usuarios concurrentes", max(8, d // 2), n, C.MEZCLA_GENERAL, ctx)
        niveles.append(sin_muestras(r))
    return {"escenario": "3. Solicitudes concurrentes (escalera de carga)", "niveles": niveles}


def _analisis_caida(r, t_corte, t_vuelta, instancias_afectadas):
    m = r["_muestras"]
    durante = ventana(m, t_corte, t_vuelta)
    fallos = [x for x in durante if not (200 <= x[2] < 400)]
    despues = [x for x in m if x[0] >= t_vuelta and x[4] in instancias_afectadas]
    reint = round(despues[0][0] - t_vuelta, 2) if despues else None
    fuera = [x for x in m if not (t_corte <= x[0] < t_vuelta) and not (200 <= x[2] < 400)]
    return {"corte_s": t_corte, "recuperacion_iniciada_s": t_vuelta, "peticiones_durante_la_caida": len(durante),
            "fallos_durante_la_caida": len(fallos), "porcentaje_exito_durante_la_caida": round(100 * (len(durante) - len(fallos)) / max(1, len(durante)), 2),
            "fallos_fuera_de_la_caida": len(fuera),
            "segundos_hasta_que_la_instancia_vuelve_a_recibir_trafico": reint,
            "instancias_que_respondieron_durante_la_caida": sorted({x[4] for x in durante if x[4]})}


async def esc4_cae_api(ctx, d):
    await reponer_franjas(ctx)
    ev = [(10, "cae la API 1 (proceso terminado de golpe)", lambda: compose("kill", "api1")), (28, "se enciende la API 1", lambda: compose("start", "api1"))]
    r = await ejecutar_carga("4. Interrupcion de una API", 50, 30, C.MEZCLA_GENERAL, ctx, ev)
    restaurar()
    t_c, t_v = r["marcas"][0]["t"], r["marcas"][1]["t"]
    r["analisis"] = _analisis_caida(r, t_c, t_v, {"api1"})
    return r


async def esc5_cae_vm(ctx, d):
    await reponer_franjas(ctx)
    ev = [(10, "cae la VM 1 (Nginx, API 1 y API 2, terminados de golpe)", lambda: compose("kill", "vm1", "api1", "api2")),
          (28, "se enciende la VM 1", lambda: compose("start", "api1", "api2", "vm1"))]
    r = await ejecutar_carga("5. Interrupcion de una maquina virtual", 55, 30, C.MEZCLA_GENERAL, ctx, ev)
    restaurar()
    t_c, t_v = r["marcas"][0]["t"], r["marcas"][1]["t"]
    r["analisis"] = _analisis_caida(r, t_c, t_v, {"api1", "api2"})
    return r


MEZCLA_SQL = [(0.30, "GET /api/citas/mias", C.op_mis_citas), (0.20, "GET /api/solicitudes/{id}/resultados", C.op_resultados),
              (0.10, "GET /api/medico/solicitudes", C.op_medico_solicitudes), (0.20, "GET /api/examenes", C.op_examenes),
              (0.20, "POST /api/citas", C.op_reservar)]


async def esc6_cae_sql(ctx, d):
    await reponer_franjas(ctx)
    esperar_replicacion(ctx)
    ev = [(15, "cae Azure SQL (local, terminado de golpe)", lambda: compose("kill", "mssql")), (35, "se enciende Azure SQL (local)", lambda: compose("start", "mssql"))]
    r = await ejecutar_carga("6. Interrupcion de Azure SQL", 75, 25, MEZCLA_SQL, ctx, ev)
    restaurar()
    t_c, t_v = r["marcas"][0]["t"], r["marcas"][1]["t"]
    m = r["_muestras"]
    durante = ventana(m, t_c, t_v)
    por_op = {}
    for op in {x[3] for x in durante}:
        xs = [x for x in durante if x[3] == op]
        ok = [x for x in xs if 200 <= x[2] < 400]
        por_op[op] = {"peticiones": len(xs), "exitosas": len(ok), "desde_supabase": sum(1 for x in ok if x[5] == "supabase"),
                      "estados": {str(k): v for k, v in __import__("collections").Counter(x[2] for x in xs).items()}}
    primera_supabase = next((x[0] for x in m if x[0] >= t_c and x[5] == "supabase"), None)
    primera_escritura = next((x[0] for x in m if x[0] >= t_v and x[3] == "POST /api/citas" and 200 <= x[2] < 400), None)
    primera_lectura_azure = next((x[0] for x in m if x[0] >= t_v and x[5] == "azure_sql"), None)
    r["analisis"] = {"corte_s": t_c, "recuperacion_iniciada_s": t_v, "por_operacion_durante_la_caida": por_op,
                     "segundos_hasta_atender_desde_supabase": round(primera_supabase - t_c, 2) if primera_supabase else None,
                     "segundos_hasta_volver_a_leer_de_azure_sql": round(primera_lectura_azure - t_v, 2) if primera_lectura_azure else None,
                     "segundos_hasta_volver_a_escribir": round(primera_escritura - t_v, 2) if primera_escritura else None}
    return r


async def esc7_supabase(ctx, d):
    await reponer_franjas(ctx, 300)
    esperar_replicacion(ctx)
    base = await ejecutar_carga("7a. Lecturas desde Azure SQL (referencia)", d, 20, C.MEZCLA_LECTURAS_CONTINGENCIA, ctx)
    compose("kill", "mssql")
    time.sleep(4)
    try:
        # Se espera a que la contingencia este ESTABLECIDA en los 8 procesos (cada uno detecta la caida por su cuenta): 60 lecturas
        # seguidas, rapidas y desde Supabase, con una conexion NUEVA por peticion para que el balanceador reparta entre todos.
        # La transicion (deteccion) se mide aparte en el escenario 6; aqui se mide el regimen estable.
        seguidas, limite = 0, time.time() + 240
        async with httpx.AsyncClient(base_url=C.BASE, timeout=60, limits=httpx.Limits(max_keepalive_connections=0)) as c:
            while time.time() < limite and seguidas < 60:
                t = time.perf_counter()
                try:
                    r = await c.get("/api/citas/mias", headers={"Authorization": f"Bearer {ctx.pacientes[0]['token']}", "Connection": "close"})
                    seguidas = seguidas + 1 if (r.headers.get("X-Fuente") == "supabase" and time.perf_counter() - t < 2.0) else 0
                except httpx.HTTPError:
                    seguidas = 0
        con = await ejecutar_carga("7b. Lecturas desde Supabase (Azure SQL caido)", d, 20, C.MEZCLA_LECTURAS_CONTINGENCIA, ctx)
    finally:
        restaurar()
    return {"escenario": "7. Consulta de informacion desde Supabase", "referencia_azure_sql": sin_muestras(base), "contingencia_supabase": sin_muestras(con)}


async def esc8_replicacion(ctx, d):
    import threading

    import psycopg
    import pymongo
    await reponer_franjas(ctx, 400)
    esperar_replicacion(ctx)
    escritos: dict[int, float] = {}
    visto_pg: dict[int, float] = {}
    visto_mg: dict[int, float] = {}
    terminado = threading.Event()

    def medir():
        """Sondea Supabase y MongoDB MIENTRAS se escribe, para medir el retraso real de cada cambio."""
        mongo = pymongo.MongoClient(MONGO_URI, serverSelectionTimeoutMS=3000)["lab_clinico"]
        limite_final = None
        with psycopg.connect(SUPABASE_DSN, connect_timeout=5, autocommit=True) as pg:
            while True:
                ids = list(escritos)
                pend_pg = [i for i in ids if i not in visto_pg]
                pend_mg = [i for i in ids if i not in visto_mg]
                ahora = time.perf_counter()
                if pend_pg:
                    for (i,) in pg.execute("SELECT id_solicitud FROM solicitud WHERE id_solicitud = ANY(%s)", (pend_pg,)).fetchall():
                        visto_pg.setdefault(i, ahora)
                if pend_mg:
                    for doc in mongo.solicitudes.find({"_id": {"$in": pend_mg}}, {"_id": 1}):
                        visto_mg.setdefault(doc["_id"], ahora)
                if terminado.is_set():
                    limite_final = limite_final or time.time() + 120
                    if (len(visto_pg) >= len(escritos) and len(visto_mg) >= len(escritos)) or time.time() > limite_final:
                        return
                time.sleep(0.02)

    hilo = threading.Thread(target=medir)
    hilo.start()
    t0 = time.perf_counter()
    async with httpx.AsyncClient(base_url=C.BASE, timeout=30) as c:
        n = 0
        while time.perf_counter() - t0 < max(10, d // 2):
            p = ctx.pacientes[n % len(ctx.pacientes)]
            r = await c.post("/api/citas", headers={"Authorization": f"Bearer {p['token']}"},
                             json={"id_franja": ctx.franja_libre(), "id_medico": ctx.id_medico, "examenes": ctx.ids_examenes})
            if r.status_code == 201:
                escritos[r.json()["id_solicitud"]] = time.perf_counter()     # instante en que la API confirma el cambio
            n += 1
            await asyncio.sleep(0.1)            # unas 8 a 10 escrituras por segundo
    terminado.set()
    await asyncio.to_thread(hilo.join)
    lag_pg = [round((visto_pg[i] - t) * 1000) for i, t in escritos.items() if i in visto_pg]
    lag_mg = [round((visto_mg[i] - t) * 1000) for i, t in escritos.items() if i in visto_mg]
    vacia = esperar_replicacion(ctx)
    estado = httpx.get(f"{C.BASE}/api/admin/replicacion", headers={"Authorization": f"Bearer {ctx.admin}"}, timeout=10).json()
    prof = compose("exec", "-T", "api1", "python", "-m", "app.consistencia", "--profundo")
    return {"escenario": "8. Verificacion de datos replicados (Supabase y MongoDB Atlas)", "escrituras": len(escritos),
            "retraso_hasta_supabase_ms": C.estadisticas_ms(lag_pg), "retraso_hasta_mongodb_ms": C.estadisticas_ms(lag_mg),
            "sin_replicar_al_terminar": {"supabase": len(escritos) - len(visto_pg), "mongodb": len(escritos) - len(visto_mg)},
            "cola_vacia": vacia, "cola": estado["cola"], "consistente": estado["consistente"],
            "conteos_por_tabla": {t: v for t, v in estado["tablas"].items()}, "mongo": estado["mongo"],
            "_lags": {"supabase": lag_pg, "mongodb": lag_mg},
            "comparacion_fila_por_fila": prof.stdout.strip().splitlines(), "comparacion_exitosa": prof.returncode == 0}


MEZCLA_REST_SOAP = [(0.2, "REST GET /api/examenes", C.op_examenes), (0.15, "REST GET /api/franjas", C.op_rest_disponibilidad),
                    (0.15, "REST GET /api/solicitudes/{id}/resultados", C.op_resultados),
                    (0.25, "SOAP ConsultarDisponibilidad", C.op_soap_disponibilidad), (0.25, "SOAP ConsultarResultados", C.op_soap_resultados)]


async def esc9_rest_soap(ctx, d):
    r = await ejecutar_carga("9. Consumo de servicios REST y SOAP", d, 30, MEZCLA_REST_SOAP, ctx)
    return r


def _jwt_sin_firma(ctx) -> str:
    b = lambda d: base64.urlsafe_b64encode(json.dumps(d).encode()).rstrip(b"=").decode()  # noqa: E731
    return f"{b({'alg': 'none', 'typ': 'JWT'})}.{b({'sub': '1', 'rol': 'ADMINISTRADOR', 'permisos': ['usuario:gestionar'], 'exp': 4102444800})}."


async def esc10_seguridad(ctx, d):
    roles = {"paciente": ctx.pacientes[0]["token"], "laboratorista": ctx.lab, "medico": ctx.medico, "administrador": ctx.admin,
             "sistema_externo": ctx.externo, "sin_sesion": None}
    sobre = ('<soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/"><soap:Body><ConsultarDisponibilidad xmlns="urn:laboratorio-clinico">'
             '<fecha>2100-01-01</fecha></ConsultarDisponibilidad></soap:Body></soap:Envelope>')
    pasa = lambda *r: set(r)  # noqa: E731
    matriz = [  # (metodo, ruta, cuerpo, {rol: estados aceptables}); el resto de roles debe ser 403 o 401 sin sesion
        ("GET", "/api/citas/mias", None, {"paciente": pasa(200)}),
        ("POST", "/api/citas", {}, {"paciente": pasa(400)}),
        ("GET", "/api/pagos/mios", None, {"paciente": pasa(200)}),
        ("GET", "/api/notificaciones/mias", None, {"paciente": pasa(200)}),
        ("GET", "/api/solicitudes/pendientes", None, {"laboratorista": pasa(200), "administrador": pasa(200)}),
        ("POST", "/api/resultados", {}, {"laboratorista": pasa(400)}),
        ("GET", "/api/medico/solicitudes", None, {"medico": pasa(200)}),
        ("POST", "/api/solicitudes/1/observaciones", {}, {"medico": pasa(400)}),
        ("GET", "/api/admin/usuarios", None, {"administrador": pasa(200)}),
        ("POST", "/api/admin/usuarios", {}, {"administrador": pasa(400)}),
        ("GET", "/api/admin/examenes", None, {"administrador": pasa(200)}),
        ("GET", "/api/admin/replicacion", None, {"administrador": pasa(200)}),
        ("GET", "/api/reportes/administrativo?desde=2100-01-01&hasta=2100-12-31", None, {"administrador": pasa(200)}),
        ("POST", "/api/franjas", {}, {"administrador": pasa(400)}),
        ("POST", "/soap", sobre, {"sistema_externo": pasa(200)}),
    ]
    filas, fallos = [], 0
    async with httpx.AsyncClient(base_url=C.BASE, timeout=20) as c:
        for metodo, ruta, cuerpo, permitidos in matriz:
            for rol, token in roles.items():
                cab = {"Authorization": f"Bearer {token}"} if token else {}
                if ruta == "/soap":
                    r = await c.post(ruta, content=cuerpo, headers={**cab, "Content-Type": "text/xml"})
                elif metodo == "GET":
                    r = await c.get(ruta, headers=cab)
                else:
                    r = await c.post(ruta, json=cuerpo, headers=cab)
                esperado = permitidos.get(rol) or ({401} if rol == "sin_sesion" else {403})
                ok = r.status_code in esperado
                fallos += not ok
                filas.append({"rol": rol, "peticion": f"{metodo} {ruta.split('?')[0]}", "esperado": sorted(esperado), "obtenido": r.status_code, "correcto": ok})
        ataques = []
        for nombre, req, esperado in [
            ("Token con la firma alterada", c.get("/api/citas/mias", headers={"Authorization": f"Bearer {ctx.pacientes[0]['token'][:-4]}abcd"}), {401}),
            ("Token sin firma (alg none) que dice ser administrador", c.get("/api/admin/usuarios", headers={"Authorization": f"Bearer {_jwt_sin_firma(ctx)}"}), {401}),
            ("Inyeccion SQL en el inicio de sesion", c.post("/api/auth/login", json={"correo": "' OR 1=1 --", "password": "x"}), {401, 400}),
            ("Inyeccion SQL en un parametro de la URL", c.get("/api/franjas?fecha=2100-01-01' OR '1'='1", headers={"Authorization": f"Bearer {ctx.pacientes[0]['token']}"}), {400}),
            ("Un paciente intenta ver el informe de otro", c.get(f"/api/solicitudes/{ctx.solicitudes_pagadas[0]['id']}/informe.pdf", headers={"Authorization": f"Bearer {ctx.pacientes[-1]['token']}"}), {404}),
            ("Un paciente intenta ver resultados de otro", c.get(f"/api/solicitudes/{ctx.solicitudes_pagadas[0]['id']}/resultados", headers={"Authorization": f"Bearer {ctx.pacientes[-1]['token']}"}), {404}),
            ("Webhook de pago con firma falsa", c.post("/api/pagos/webhook/stripe", content=b"{}", headers={"Stripe-Signature": "t=1,v1=00"}), {400}),
        ]:
            r = await req
            ok = r.status_code in esperado
            fallos += not ok
            ataques.append({"prueba": nombre, "esperado": sorted(esperado), "obtenido": r.status_code, "correcto": ok})
        auto = (await c.get("/api/auth/yo", headers={"Authorization": f"Bearer {ctx.admin}"})).json()
        # un administrador no puede desactivarse a si mismo
        r = await c.put(f"/api/admin/usuarios/{auto['id_usuario']}/activo", json={"activo": False}, headers={"Authorization": f"Bearer {ctx.admin}"})
        ataques.append({"prueba": "El administrador intenta desactivar su propia cuenta", "esperado": [409], "obtenido": r.status_code, "correcto": r.status_code == 409})
        fallos += r.status_code != 409
    return {"escenario": "10. Verificacion de acceso seguro y roles", "comprobaciones_de_roles": len(filas), "comprobaciones_de_ataques": len(ataques),
            "fallos": fallos, "matriz": filas, "ataques": ataques,
            "pendiente_en_azure": ["HTTPS con certificado Let's Encrypt valido", "acceso publico bloqueado a bases de datos y servicios administrativos (reglas de red)"]}


ESCENARIOS = {1: esc1_una_api, 2: esc2_cuatro_apis, 3: esc3_concurrentes, 4: esc4_cae_api, 5: esc5_cae_vm,
              6: esc6_cae_sql, 7: esc7_supabase, 8: esc8_replicacion, 9: esc9_rest_soap, 10: esc10_seguridad}


# ============================================================ experimento de concurrencia (Fase VI)
def experimento_concurrencia(rapido: bool) -> dict:
    salida = {}
    for espera in (20, 0):
        r = compose("exec", "-T", "api1", "python", "-m", "app.experimentos.concurrencia", "--rondas", "30" if rapido else "100",
                    "--sesiones", "8", "--espera", str(espera), timeout=900)
        salida[f"espera_{espera}_ms"] = json.loads(r.stdout)
    return salida


# ============================================================ informe y graficos
def graficos(res: dict, carpeta: Path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    plt.rcParams.update({"font.size": 10, "axes.spines.top": False, "axes.spines.right": False})

    def barras_latencia(datos: dict, titulo, archivo):
        fig, ax = plt.subplots(figsize=(7, 4))
        nombres = list(datos)
        ancho = 0.25
        for i, (k, c) in enumerate((("p50", "#9ca3af"), ("p95", "#4b5563"), ("p99", "#0a0a0a"))):
            ax.bar([x + (i - 1) * ancho for x in range(len(nombres))], [datos[n].get(k) or 0 for n in nombres], ancho, label=k, color=c)
        ax.set_xticks(range(len(nombres)), [f"{n}\n{datos[n].get('rps', '')} req/s" for n in nombres])
        ax.set_ylabel("Latencia (ms)")
        ax.set_title(titulo)
        ax.legend()
        fig.tight_layout()
        fig.savefig(carpeta / archivo, dpi=140)
        plt.close(fig)

    if "1" in res and "2" in res:
        d = {}
        for k, nom in (("1", "1 API"), ("2", "4 APIs")):
            e = res[k]["latencia_ms_exitosas"]
            d[nom] = {**e, "rps": res[k]["peticiones_por_segundo"]}
        barras_latencia(d, "Una API frente a cuatro APIs (40 usuarios concurrentes)", "01_una_api_vs_cuatro.png")
    if "3" in res:
        n = res["3"]["niveles"]
        fig, ax = plt.subplots(figsize=(7, 4))
        x = [e["usuarios_concurrentes"] for e in n]
        ax.plot(x, [e["peticiones_por_segundo"] for e in n], marker="o", color="#0a0a0a", label="Peticiones por segundo")
        ax.set_xlabel("Usuarios concurrentes")
        ax.set_ylabel("Peticiones por segundo")
        ax2 = ax.twinx()
        ax2.plot(x, [e["latencia_ms_exitosas"].get("p95") for e in n], marker="s", color="#b42318", label="Latencia p95 (ms)")
        ax2.set_ylabel("Latencia p95 (ms)")
        ax2.spines["top"].set_visible(False)
        fig.legend(loc="upper left", bbox_to_anchor=(0.1, 0.92))
        ax.set_title("Escalera de carga con cuatro APIs")
        fig.tight_layout()
        fig.savefig(carpeta / "03_escalera_de_carga.png", dpi=140)
        plt.close(fig)
    for k, archivo, titulo in (("4", "04_caida_api.png", "Interrupcion de una API"), ("5", "05_caida_vm.png", "Interrupcion de una VM"),
                               ("6", "06_caida_azure_sql.png", "Interrupcion de Azure SQL")):
        if k in res:
            s = res[k]["serie_por_segundo"]
            fig, ax = plt.subplots(figsize=(8, 3.8))
            ax.bar([e["s"] for e in s], [e["ok"] for e in s], color="#4b5563", label="Exitosas")
            ax.bar([e["s"] for e in s], [e["fallo"] for e in s], bottom=[e["ok"] for e in s], color="#b42318", label="Fallidas")
            for m in res[k]["marcas"]:
                ax.axvline(m["t"], color="#0a0a0a", linestyle="--", linewidth=1)
                ax.text(m["t"], ax.get_ylim()[1] * 0.97, " " + m["evento"], rotation=90, va="top", fontsize=8)
            ax.set_xlabel("Segundo de la prueba")
            ax.set_ylabel("Peticiones por segundo")
            ax.set_title(titulo)
            ax.legend(loc="upper right")
            fig.tight_layout()
            fig.savefig(carpeta / archivo, dpi=140)
            plt.close(fig)
    if "7" in res:
        a, b = res["7"]["referencia_azure_sql"], res["7"]["contingencia_supabase"]
        barras_latencia({"Azure SQL": {**a["latencia_ms_exitosas"], "rps": a["peticiones_por_segundo"]},
                         "Supabase": {**b["latencia_ms_exitosas"], "rps": b["peticiones_por_segundo"]}},
                        "Lecturas de citas y resultados: Azure SQL frente a Supabase", "07_supabase.png")
    if "8" in res:
        fig, ax = plt.subplots(figsize=(7, 3.8))
        ax.hist([res["8"]["_lags"]["supabase"], res["8"]["_lags"]["mongodb"]], bins=20, label=["Supabase", "MongoDB Atlas"], color=["#4b5563", "#0a0a0a"])
        ax.set_xlabel("Retraso de la replicacion (ms)")
        ax.set_ylabel("Escrituras")
        ax.set_title("Cuanto tarda un cambio en aparecer en cada base")
        ax.legend()
        fig.tight_layout()
        fig.savefig(carpeta / "08_retraso_replicacion.png", dpi=140)
        plt.close(fig)
    if "concurrencia" in res:
        fig, ax = plt.subplots(figsize=(8, 4))
        modos = list(res["concurrencia"]["espera_20_ms"]["modos"])
        for i, (k, c) in enumerate((("espera_20_ms", "#0a0a0a"), ("espera_0_ms", "#9ca3af"))):
            ax.bar([x + (i - 0.5) * 0.38 for x in range(len(modos))], [res["concurrencia"][k]["modos"][m]["porcentaje_rondas_con_duplicado"] for m in modos],
                   0.38, label=f"{k.split('_')[1]} ms entre comprobar e insertar", color=c)
        ax.set_xticks(range(len(modos)), [m.replace("_", "\n") for m in modos])
        ax.set_ylabel("Rondas con reserva duplicada (%)")
        ax.set_title("Misma franja reservada por 8 sesiones a la vez")
        ax.legend()
        fig.tight_layout()
        fig.savefig(carpeta / "10_concurrencia_con_y_sin_proteccion.png", dpi=140)
        plt.close(fig)


def resumen_md(res: dict, entorno: dict) -> str:
    L = ["# Pruebas experimentales (Fase X) y experimento de concurrencia (Fase VI)", "",
         f"Fecha: {entorno['fecha']}. **Entorno:** {entorno['topologia']}.", "",
         ("Los tiempos de un cliente por Internet incluyen la latencia de la red del cliente hasta Brasil; la comparacion de capacidad entre 1 y 4 APIs "
          "se complementa con una medicion desde dentro de Azure." if str(entorno['topologia']).startswith("Azure") else
          "Entorno local: los tiempos son una referencia relativa entre escenarios; los valores finales se miden en Azure."), "",
         f"Equipo cliente de la carga: {entorno['cpu']} hilos de CPU, {entorno['memoria_gb']} GB de RAM. Cada API: gunicorn con 2 procesos y 4 hilos."]

    def tabla(r):
        e = r["latencia_ms_exitosas"]
        return (f"| {r['escenario']} | {r['usuarios_concurrentes']} | {r['peticiones']} | {r['porcentaje_exito']} % | {r['peticiones_por_segundo']} | "
                f"{e.get('promedio')} | {e.get('p50')} | {e.get('p95')} | {e.get('p99')} | {e.get('max')} |")
    cab = ["| Escenario | Usuarios | Peticiones | Exito | Req/s | Prom. ms | p50 | p95 | p99 | Max |", "|---|---|---|---|---|---|---|---|---|---|"]
    L += ["", "## Escenarios 1 y 2: una API frente a cuatro", ""] + cab
    for k in ("1", "2"):
        if k in res:
            L.append(tabla(res[k]))
            L.append(f"\nReparto por instancia ({res[k]['escenario']}): {res[k]['por_instancia']}\n")
    if "3" in res:
        L += ["", "## Escenario 3: solicitudes concurrentes", ""] + cab + [tabla(n) for n in res["3"]["niveles"]]
    for k in ("4", "5"):
        if k in res:
            a = res[k]["analisis"]
            L += ["", f"## Escenario {res[k]['escenario']}", "", f"Eventos: {res[k]['marcas']}", "",
                  f"- Peticiones durante la caida: {a['peticiones_durante_la_caida']}, fallidas: {a['fallos_durante_la_caida']} "
                  f"({a['porcentaje_exito_durante_la_caida']} % de exito).",
                  f"- Fallos fuera de la caida: {a['fallos_fuera_de_la_caida']}.",
                  f"- Instancias que respondieron durante la caida: {a['instancias_que_respondieron_durante_la_caida']}.",
                  f"- Segundos hasta que la instancia vuelve a recibir trafico: {a['segundos_hasta_que_la_instancia_vuelve_a_recibir_trafico']}."]
    if "6" in res:
        a = res["6"]["analisis"]
        L += ["", "## Escenario 6: interrupcion de Azure SQL", "", f"Eventos: {res['6']['marcas']}", "",
              f"- Segundos hasta atender desde Supabase: {a['segundos_hasta_atender_desde_supabase']}.",
              f"- Segundos hasta volver a leer de Azure SQL: {a['segundos_hasta_volver_a_leer_de_azure_sql']}.",
              f"- Segundos hasta volver a escribir: {a['segundos_hasta_volver_a_escribir']}.", "",
              "| Operacion durante la caida | Peticiones | Exitosas | Desde Supabase | Estados |", "|---|---|---|---|---|"]
        L += [f"| {op} | {v['peticiones']} | {v['exitosas']} | {v['desde_supabase']} | {v['estados']} |" for op, v in a["por_operacion_durante_la_caida"].items()]
    if "7" in res:
        L += ["", "## Escenario 7: consulta desde Supabase", ""] + cab + [tabla(res["7"]["referencia_azure_sql"]), tabla(res["7"]["contingencia_supabase"])]
    if "8" in res:
        r = res["8"]
        L += ["", "## Escenario 8: datos replicados", "", f"- Escrituras: {r['escrituras']}.",
              f"- Retraso hasta Supabase (ms): {r['retraso_hasta_supabase_ms']}.", f"- Retraso hasta MongoDB (ms): {r['retraso_hasta_mongodb_ms']}.",
              f"- Sin replicar al terminar: {r['sin_replicar_al_terminar']}. Cola vacia: {r['cola_vacia']}. Consistente: {r['consistente']}.",
              f"- Comparacion fila por fila exitosa: {r['comparacion_exitosa']}.", "", "```", *r["comparacion_fila_por_fila"], "```"]
    if "9" in res:
        L += ["", "## Escenario 9: REST y SOAP", "", "| Operacion | Peticiones | Exitosas | p50 ms | p95 ms |", "|---|---|---|---|---|"]
        L += [f"| {op} | {v['peticiones']} | {v['exitosas']} | {v['latencia_ms'].get('p50')} | {v['latencia_ms'].get('p95')} |" for op, v in res["9"]["por_operacion"].items()]
    if "10" in res:
        r = res["10"]
        L += ["", "## Escenario 10: acceso seguro y roles", "",
              f"- Comprobaciones de roles: {r['comprobaciones_de_roles']}. Ataques simulados: {r['comprobaciones_de_ataques']}. **Fallos: {r['fallos']}.**",
              f"- Pendiente en Azure: {', '.join(r['pendiente_en_azure'])}.", "", "| Ataque simulado | Esperado | Obtenido |", "|---|---|---|"]
        L += [f"| {a['prueba']} | {a['esperado']} | {a['obtenido']} {'✓' if a['correcto'] else '✗'} |" for a in r["ataques"]]
    if "concurrencia" in res:
        L += ["", "## Fase VI: concurrencia con y sin proteccion", "", "| Modo | Duplicadas (espera 20 ms) | Duplicadas (espera 0 ms) | Reservas de mas (20 ms) |", "|---|---|---|---|"]
        a, b = res["concurrencia"]["espera_20_ms"]["modos"], res["concurrencia"]["espera_0_ms"]["modos"]
        L += [f"| {m} | {a[m]['porcentaje_rondas_con_duplicado']} % | {b[m]['porcentaje_rondas_con_duplicado']} % | {a[m]['reservas_de_mas']} |" for m in a]
    return "\n".join(L) + "\n"


async def principal(args):
    carpeta = RAIZ / "evidencias" / "pruebas" / datetime.now().strftime("%Y%m%d-%H%M%S")
    carpeta.mkdir(parents=True, exist_ok=True)
    d = 12 if args.rapido else 30
    elegidos = [int(x) for x in args.solo.split(",")] if args.solo else list(ESCENARIOS)
    entorno = {"fecha": datetime.now().strftime("%Y-%m-%d %H:%M"), "cpu": os.cpu_count(), "so": platform.system(),
               "memoria_gb": round(os.sysconf("SC_PAGE_SIZE") * os.sysconf("SC_PHYS_PAGES") / 1e9),
               "docker": subprocess.run(["docker", "--version"], capture_output=True, text=True).stdout.strip(),
               "topologia": os.environ.get("LOAD_TOPOLOGIA", "local: lb -> vm1, vm2 (Nginx) -> api1..api4 (gunicorn 2 procesos x 4 hilos) -> SQL Server local"),
               "modo": "rapido" if args.rapido else "completo"}
    print("Preparando datos de prueba...", flush=True)
    restaurar()
    ctx = await preparar(pacientes=30, franjas=400, pagadas=8)
    res: dict = {}
    for n in elegidos:
        print(f"\n=== Escenario {n} ===", flush=True)
        t = time.time()
        r = await ESCENARIOS[n](ctx, d)
        res[str(n)] = r
        resumen_corto = {k: r.get(k) for k in ("peticiones", "porcentaje_exito", "peticiones_por_segundo")}
        print(f"  listo en {time.time() - t:.0f}s {resumen_corto if resumen_corto['peticiones'] else ''}", flush=True)
        (carpeta / "resultados.json").write_text(json.dumps({k: (sin_muestras(v) if isinstance(v, dict) else v) for k, v in res.items()}, ensure_ascii=False, indent=1))
    if not args.sin_concurrencia:
        print("\n=== Fase VI: concurrencia con y sin proteccion ===", flush=True)
        res["concurrencia"] = experimento_concurrencia(args.rapido)
        (carpeta / "experimento_concurrencia.json").write_text(json.dumps(res["concurrencia"], ensure_ascii=False, indent=1))
    restaurar()
    limpio = {k: (sin_muestras(v) if isinstance(v, dict) else v) for k, v in res.items()}
    for v in limpio.values():
        if isinstance(v, dict):
            v.pop("_lags", None)
    (carpeta / "resultados.json").write_text(json.dumps(limpio, ensure_ascii=False, indent=1))
    (carpeta / "entorno.json").write_text(json.dumps(entorno, ensure_ascii=False, indent=1))
    graficos(res, carpeta)
    (carpeta / "resumen.md").write_text(resumen_md(res, entorno))
    print(f"\nEvidencias guardadas en {carpeta.relative_to(RAIZ)}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--solo", help="escenarios a ejecutar, por ejemplo 1,2,4")
    ap.add_argument("--rapido", action="store_true")
    ap.add_argument("--sin-concurrencia", action="store_true")
    asyncio.run(principal(ap.parse_args()))
