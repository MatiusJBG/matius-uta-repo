"""Experimento de la Fase VI: reservar la MISMA franja desde varias sesiones a la vez, con y sin proteccion.

Ejecutar dentro del contenedor de la API (tiene el driver ODBC y las credenciales por entorno):
  docker compose exec -T api1 python -m app.experimentos.concurrencia --rondas 100 --sesiones 8 --espera 20
Imprime un JSON con los resultados de cada modo (ver db/07_experimento_concurrencia.sql).
"""
import argparse
import json
import statistics
import threading
import time

from ..db import conexion

MODOS = ["SIN_PROTECCION", "TRANSACCION", "BLOQUEO", "RESTRICCION", "COMPLETA"]


def intento(modo, ronda, franja, sesion, espera, barrera, resultados):
    try:
        with conexion() as conn:
            cur = conn.cursor()
            barrera.wait(timeout=30)                 # todas las sesiones salen a la vez
            t = time.perf_counter()
            try:
                cur.execute("EXEC dbo.sp_exp_reservar ?, ?, ?, ?, ?", (modo, ronda, franja, sesion, espera))
                resultados.append(("exito", time.perf_counter() - t))
            except Exception as exc:  # noqa: BLE001 - se clasifica el error por su numero
                texto = str(exc)
                tipo = ("rechazo_validacion" if "50017" in texto else "rechazo_restriccion" if ("2601" in texto or "2627" in texto)
                        else "deadlock" if "1205" in texto else "error")
                resultados.append((tipo, time.perf_counter() - t))
    except threading.BrokenBarrierError:
        resultados.append(("error", 0.0))


def ejecutar(rondas: int, sesiones: int, espera: int) -> dict:
    with conexion() as conn:
        conn.cursor().execute("DELETE FROM dbo.exp_cita")
    salida = {}
    for modo in MODOS:
        resultados: list[tuple[str, float]] = []
        for ronda in range(1, rondas + 1):
            barrera = threading.Barrier(sesiones)
            hilos = [threading.Thread(target=intento, args=(modo, ronda, ronda, s, espera, barrera, resultados))
                     for s in range(sesiones)]
            for h in hilos:
                h.start()
            for h in hilos:
                h.join()
        with conexion() as conn:
            filas = conn.cursor().execute(
                "SELECT ronda, COUNT(*) FROM dbo.exp_cita WHERE modo = ? GROUP BY ronda", (modo,)).fetchall()
        por_ronda = {r: n for r, n in filas}
        duplicadas = [r for r, n in por_ronda.items() if n > 1]
        conteo = {}
        for tipo, _ in resultados:
            conteo[tipo] = conteo.get(tipo, 0) + 1
        latencias = sorted(t * 1000 for _, t in resultados)
        salida[modo] = {
            "rondas": rondas, "sesiones_por_ronda": sesiones,
            "rondas_con_reserva_duplicada": len(duplicadas),
            "porcentaje_rondas_con_duplicado": round(100 * len(duplicadas) / rondas, 1),
            "reservas_de_mas": sum(n - 1 for n in por_ronda.values() if n > 1),
            "rondas_sin_ninguna_reserva": rondas - len(por_ronda),
            "resultado_de_los_intentos": conteo,
            "latencia_ms": {"promedio": round(statistics.mean(latencias), 1) if latencias else None,
                            "p95": round(latencias[int(len(latencias) * 0.95) - 1], 1) if latencias else None},
        }
    return {"rondas": rondas, "sesiones": sesiones, "espera_entre_comprobar_e_insertar_ms": espera, "modos": salida}


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--rondas", type=int, default=100)
    ap.add_argument("--sesiones", type=int, default=8)
    ap.add_argument("--espera", type=int, default=20)
    a = ap.parse_args()
    print(json.dumps(ejecutar(a.rondas, a.sesiones, a.espera), ensure_ascii=False, indent=2))
