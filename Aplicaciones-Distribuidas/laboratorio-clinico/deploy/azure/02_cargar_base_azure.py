"""Carga el esquema, los procedimientos, los triggers de replicacion y los datos de prueba en Azure SQL.

Usa el sqlcmd del contenedor de SQL Server (no hay que instalar nada) y toma las credenciales del .env a traves de
`docker compose config`, sin imprimirlas. ADVERTENCIA: db/01_esquema.sql BORRA y recrea las tablas de la base.
Uso:  LB_PUERTO=8090 python3 deploy/azure/02_cargar_base_azure.py [--solo-usuario]
Genera deploy/azure/clave_api_sql (contrasena del usuario lab_api; permisos 600) si no existe.
"""
import json
import os
import pathlib
import secrets
import string
import subprocess
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[2]
CLAVE_API = RAIZ / "deploy" / "azure" / "clave_api_sql"
IMAGEN = "mcr.microsoft.com/mssql/server:2022-latest"


def configuracion() -> dict:
    r = subprocess.run(["docker", "compose", "--profile", "azure", "config", "--format", "json"], cwd=RAIZ,
                       capture_output=True, text=True, check=True)
    cfg = json.loads(r.stdout)["services"]["azure-sql-tools"]["environment"]
    respaldo = RAIZ / "deploy" / "azure" / "clave_admin_sql"      # clave restablecida con az, si el .env no la tiene
    if not cfg["AZURE_SQL_ADMIN_PASSWORD"] and respaldo.exists():
        cfg["AZURE_SQL_ADMIN_PASSWORD"] = respaldo.read_text().strip()
    return cfg


def clave_api() -> str:
    if not CLAVE_API.exists():
        alfabeto = string.ascii_letters + string.digits
        CLAVE_API.write_text("".join(secrets.choice(alfabeto) for _ in range(24)))
        CLAVE_API.chmod(0o600)
    return CLAVE_API.read_text().strip()


def sqlcmd(cfg: dict, *args: str, extra_env: dict | None = None) -> str:
    entorno = {**os.environ, "SQLCMDPASSWORD": cfg["AZURE_SQL_ADMIN_PASSWORD"], **(extra_env or {})}
    cmd = ["docker", "run", "--rm", "-v", f"{RAIZ}/db:/scripts:ro", "-e", "SQLCMDPASSWORD",
           *[x for k in (extra_env or {}) for x in ("-e", k)],
           "--entrypoint", "/opt/mssql-tools18/bin/sqlcmd", IMAGEN,
           "-S", cfg["AZURE_SQL_SERVER"], "-d", cfg["AZURE_SQL_DB"], "-U", cfg["AZURE_SQL_ADMIN_USER"], "-I", "-b", *args]
    r = subprocess.run(cmd, env=entorno, capture_output=True, text=True, timeout=900)
    salida = (r.stdout + r.stderr).replace(cfg["AZURE_SQL_ADMIN_PASSWORD"], "***")
    if extra_env:
        for v in extra_env.values():
            salida = salida.replace(v, "***")
    if r.returncode != 0:
        sys.exit(f"FALLO ({' '.join(args)[:60]}):\n{salida[-800:]}")
    return salida


def main():
    cfg = configuracion()
    if not cfg["AZURE_SQL_ADMIN_PASSWORD"]:
        sys.exit("Falta AZURE_SQL_ADMIN_PASSWORD en el .env")
    print(sqlcmd(cfg, "-h", "-1", "-W", "-Q",
                 "SET NOCOUNT ON; SELECT DB_NAME(), (SELECT is_read_committed_snapshot_on FROM sys.databases WHERE name = DB_NAME()), "
                 "(SELECT COUNT(*) FROM sys.tables)").strip(), "<- base, RCSI activo, tablas actuales")
    if "--solo-usuario" not in sys.argv:
        for f in ("01_esquema", "02_procedimientos", "06_replicacion", "03_datos_prueba", "07_experimento_concurrencia"):
            print(f"[azure] {f}.sql ...", end=" ", flush=True)
            sqlcmd(cfg, "-i", f"/scripts/{f}.sql")
            print("OK")
    sqlcmd(cfg, "-i", "/scripts/05_usuario_api_azure.sql", extra_env={"API_PASSWORD": clave_api()})   # sqlcmd lee $(API_PASSWORD) del entorno
    print("[azure] usuario contenido lab_api: OK")
    print(sqlcmd(cfg, "-h", "-1", "-W", "-Q", "SET NOCOUNT ON; SELECT (SELECT COUNT(*) FROM sys.tables), (SELECT COUNT(*) FROM dbo.usuario), "
                 "(SELECT COUNT(*) FROM dbo.cola_replicacion)").strip(), "<- tablas, usuarios, eventos en la cola")


if __name__ == "__main__":
    main()
