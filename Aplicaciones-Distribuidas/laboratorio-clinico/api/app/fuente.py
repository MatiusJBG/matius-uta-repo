"""Lectura con contingencia.

Las consultas permitidas en contingencia (citas y resultados) se escriben UNA vez en un SQL comun a
Azure SQL y a Postgres. Se leen de Azure SQL; si esta caida se leen de Supabase, solo lectura.
Tras detectar la caida se evita volver a intentar Azure SQL durante unos segundos, para que cada
peticion no espere el tiempo de espera de la conexion.
"""
import logging

import psycopg
import pyodbc
from flask import g

from . import pg
from .db import _valor, abrir_circuito, circuito_abierto, fetch_all
from .errors import ApiError, es_caida

log = logging.getLogger("fuente")


def _usar_azure() -> bool:
    """Normal: se lee de Azure SQL. Con el circuito abierto (caida detectada) se lee de Supabase sin esperar nada; el vigilante de
    db.py comprueba en segundo plano cuando la base vuelve y cierra el circuito."""
    return not circuito_abierto()


def _a_postgres(sql: str) -> str:
    return sql.replace("dbo.", "").replace("?", "%s")


def leer(sql: str, params: tuple = ()) -> list[dict]:
    if not pg.configurada():
        return fetch_all(sql, params)
    if _usar_azure():
        try:
            filas = fetch_all(sql, params)
            g.fuente = "azure_sql"
            return filas
        except pyodbc.Error as exc:
            if not es_caida(exc):
                raise                      # un defecto de la consulta no es una caida: no se enmascara
            abrir_circuito()
            log.warning("Azure SQL no responde (%s): se atiende desde Supabase en modo contingencia", str(exc)[:160])
    try:
        with pg.prestada() as conn:
            filas = conn.execute(_a_postgres(sql), params).fetchall()
    except psycopg.Error as exc:
        log.error("Supabase tampoco responde: %s", type(exc).__name__)
        raise ApiError(503, "Modo contingencia: la base de respaldo tampoco esta disponible.")
    g.fuente = "supabase"
    g.contingencia = True
    return [{k: _valor(v) for k, v in fila.items()} for fila in filas]


def leer_uno(sql: str, params: tuple = ()) -> dict | None:
    filas = leer(sql, params)
    return filas[0] if filas else None


def encabezados(response):
    """Indica en cada respuesta de lectura de donde salieron los datos."""
    if getattr(g, "fuente", None):
        response.headers["X-Fuente"] = g.fuente
    if getattr(g, "contingencia", False):
        response.headers["X-Modo-Contingencia"] = "true"
    return response
