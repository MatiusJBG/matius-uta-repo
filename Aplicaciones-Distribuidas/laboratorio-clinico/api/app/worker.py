"""Proceso del notificador: python -m app.worker"""
import logging
import os
import signal
import time

from .notificador import procesar_lote

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(name)s %(levelname)s %(message)s")
log = logging.getLogger("worker")
_activo = True


def _detener(*_):
    global _activo
    _activo = False


def main():
    signal.signal(signal.SIGTERM, _detener)
    signal.signal(signal.SIGINT, _detener)
    intervalo = float(os.environ.get("NOTIF_INTERVALO", "2"))
    log.info("Notificador iniciado (modo correo: %s, intervalo %ss)", os.environ.get("CORREO"), intervalo)
    while _activo:
        try:
            if procesar_lote() == 0:
                time.sleep(intervalo)
        except Exception as exc:  # noqa: BLE001 - si la base no responde, se espera y se reintenta
            log.error("No se pudo procesar la cola: %s", type(exc).__name__)
            time.sleep(max(intervalo, 3))
    log.info("Notificador detenido")


if __name__ == "__main__":
    main()
