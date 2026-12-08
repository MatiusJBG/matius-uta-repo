"""Conexion a la base de contingencia (Supabase / Postgres)."""
import os
import queue
import threading
import time
from contextlib import contextmanager

import psycopg
from psycopg.rows import dict_row


def configurada() -> bool:
    return bool(os.environ.get("SUPABASE_DSN"))


def conectar(timeout: int = 3) -> psycopg.Connection:
    return psycopg.connect(os.environ["SUPABASE_DSN"], row_factory=dict_row, connect_timeout=timeout, autocommit=True)


# Pool de conexiones para las lecturas de contingencia. Abrir una conexion a Supabase cuesta varios viajes de red (TLS) y el pooler
# gratuito limita las conexiones simultaneas: sin pool, una caida de Azure SQL saturaba Supabase justo cuando mas se necesita.
# Maximo de conexiones SIMULTANEAS a Supabase por proceso: el modo sesion del pooler gratuito admite pocas conexiones en total
# (hay 2 procesos de gunicorn por API y varias APIs). Las demas peticiones esperan su turno en vez de abrir otra conexion.
_TAM_POOL = int(os.environ.get("PG_POOL", "2"))
_turnos = threading.BoundedSemaphore(_TAM_POOL)
_REVALIDAR_TRAS = 20
_pool: "queue.LifoQueue" = queue.LifoQueue()


@contextmanager
def prestada():
    """Entrega una conexion del pool (o abre una); la devuelve al terminar bien y la cierra si hubo error."""
    if not _turnos.acquire(timeout=10):
        raise psycopg.OperationalError("Supabase: demasiadas consultas en espera")
    try:
        with _prestada_sin_turno() as conn:
            yield conn
    finally:
        _turnos.release()


@contextmanager
def _prestada_sin_turno():
    item = None
    while item is None:
        try:
            conn, uso = _pool.get_nowait()
        except queue.Empty:
            break
        if time.monotonic() - uso > _REVALIDAR_TRAS:
            try:
                conn.execute("SELECT 1")
            except psycopg.Error:
                conn.close()
                continue
        item = conn
    conn = item or conectar()
    ok = False
    try:
        yield conn
        ok = True
    finally:
        if ok and _pool.qsize() < _TAM_POOL:
            _pool.put((conn, time.monotonic()))
        else:
            try:
                conn.close()
            except psycopg.Error:
                pass
