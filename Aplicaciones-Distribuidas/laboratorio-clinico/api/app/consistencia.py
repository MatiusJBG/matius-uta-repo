"""Verificacion de consistencia entre Azure SQL, Supabase y MongoDB.

`resumen()` compara conteos por tabla y claves maximas (barato; lo usa el endpoint de administracion).
`python -m app.consistencia --profundo` compara ademas fila por fila y deja el resultado como evidencia.
"""
import sys

from . import pg
from .db import fetch_all, fetch_one
from .replicador import TABLAS, _mongo


def resumen() -> dict:
    cola = {"PENDIENTE": 0, "PROCESANDO": 0, "PUBLICADO": 0, "OK": 0, "ERROR": 0}
    for fila in fetch_all("SELECT estado, COUNT(*) AS n FROM dbo.cola_replicacion GROUP BY estado"):
        cola[fila["estado"]] = fila["n"]
    tablas = {}
    with pg.conectar() as conn:
        for tabla, (pk, _) in TABLAS.items():
            sql_ = fetch_one(f"SELECT COUNT(*) AS n, COALESCE(MAX({pk}), 0) AS maximo FROM dbo.{tabla}")
            sb = conn.execute(f"SELECT COUNT(*) AS n, COALESCE(MAX({pk}), 0) AS maximo FROM {tabla}").fetchone()
            tablas[tabla] = {"azure_sql": sql_["n"], "supabase": sb["n"],
                             "ok": sql_["n"] == sb["n"] and sql_["maximo"] == sb["maximo"]}
    db = _mongo()
    mongo = {"solicitudes": db.solicitudes.count_documents({}), "auditoria": db.auditoria.count_documents({})}
    n_aud = fetch_one("SELECT COUNT(*) AS n FROM dbo.auditoria")["n"]
    mongo_ok = mongo["solicitudes"] == tablas["solicitud"]["azure_sql"] and mongo["auditoria"] == n_aud
    return {"cola": cola, "tablas": tablas, "mongo": mongo, "auditoria_azure_sql": n_aud,
            "consistente": all(t["ok"] for t in tablas.values()) and mongo_ok}


def profundo() -> bool:
    """Compara fila por fila cada tabla replicada a Supabase. Devuelve True si no hay diferencias."""
    ok = True
    with pg.conectar() as conn:
        for tabla, (pk, columnas) in TABLAS.items():
            origen = {f[pk]: f for f in fetch_all(f"SELECT {', '.join(columnas)} FROM dbo.{tabla}")}
            destino = {f[pk]: f for f in (
                {k: _norm(v) for k, v in fila.items()}
                for fila in conn.execute(f"SELECT {', '.join(columnas)} FROM {tabla}").fetchall())}
            faltan = set(origen) - set(destino)
            sobran = set(destino) - set(origen)
            distintas = [k for k in set(origen) & set(destino) if _comparable(origen[k]) != _comparable(destino[k])]
            estado = "OK" if not (faltan or sobran or distintas) else "DIFERENCIAS"
            ok &= estado == "OK"
            print(f"{tabla:20} origen={len(origen):5} destino={len(destino):5} faltan={len(faltan)} "
                  f"sobran={len(sobran)} distintas={len(distintas)}  {estado}")
    return ok


def _norm(v):
    from .db import _valor
    return _valor(v)


def _comparable(fila):
    return {k: (round(v, 3) if isinstance(v, float) else v) for k, v in fila.items()}


if __name__ == "__main__":
    if "--profundo" in sys.argv:
        sys.exit(0 if profundo() else 1)
    print(resumen())
