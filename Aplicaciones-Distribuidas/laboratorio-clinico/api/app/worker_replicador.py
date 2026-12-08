"""Procesos de la replicacion con Kafka.

  python -m app.worker_replicador publicador   Azure SQL (cola) -> topico Kafka
  python -m app.worker_replicador supabase     topico Kafka -> Supabase (Postgres)
  python -m app.worker_replicador mongo        topico Kafka -> MongoDB Atlas
"""
import logging
import os
import signal
import sys
import time

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(name)s %(levelname)s %(message)s")
log = logging.getLogger("worker_replicador")
_activo = True


def _detener(*_):
    global _activo
    _activo = False


def publicador() -> None:
    from .publicador import _productor, publicar_lote
    intervalo = float(os.environ.get("REPL_INTERVALO", "1"))
    productor = _productor()
    log.info("Publicador iniciado (intervalo %ss)", intervalo)
    while _activo:
        try:
            if publicar_lote(productor) == 0:
                time.sleep(intervalo)
        except Exception as exc:  # noqa: BLE001 - si Azure SQL no responde, se espera y se reintenta
            log.error("No se pudo publicar la cola: %s", type(exc).__name__)
            time.sleep(max(intervalo, 3))
    productor.flush(10)
    log.info("Publicador detenido")


def consumidor(destino: str) -> None:
    from .consumidor import Consumidor
    c = Consumidor(destino)
    signal.signal(signal.SIGTERM, lambda *_: setattr(c, "activo", False))
    signal.signal(signal.SIGINT, lambda *_: setattr(c, "activo", False))
    c.ejecutar()


def main():
    signal.signal(signal.SIGTERM, _detener)
    signal.signal(signal.SIGINT, _detener)
    rol = sys.argv[1] if len(sys.argv) > 1 else ""
    if rol == "publicador":
        publicador()
    elif rol in ("supabase", "mongo"):
        consumidor(rol)
    else:
        sys.exit("Uso: python -m app.worker_replicador publicador|supabase|mongo")


if __name__ == "__main__":
    main()
