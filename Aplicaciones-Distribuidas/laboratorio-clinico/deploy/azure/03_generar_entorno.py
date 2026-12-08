"""Genera deploy/azure/azure.env (permisos 600) con las variables propias de Azure. Prevalece sobre el .env del usuario.
No toca ni lee el .env. Si ya existe, conserva el JWT_SECRET para no invalidar las sesiones.
Uso: python3 deploy/azure/03_generar_entorno.py [--url-publica https://lab-clinico-uta.duckdns.org]"""
import pathlib
import secrets
import sys

AQUI = pathlib.Path(__file__).resolve().parent
SALIDA = AQUI / "azure.env"
url = sys.argv[sys.argv.index("--url-publica") + 1] if "--url-publica" in sys.argv else "http://lab-clinico-uta.duckdns.org"
previo = dict(l.split("=", 1) for l in SALIDA.read_text().splitlines() if "=" in l) if SALIDA.exists() else {}
jwt = previo.get("JWT_SECRET") or secrets.token_urlsafe(48)
valores = {
    "DB_HOST": "sqlriofrio-zqbvo.database.windows.net", "DB_PORT": "1433", "DB_NAME": "AppDistribuidas_2026_DB",
    "DB_USER": "lab_api", "DB_PASSWORD": (AQUI / "clave_api_sql").read_text().strip(), "DB_TRUST_SERVER_CERT": "no",
    "JWT_SECRET": jwt, "JWT_TTL_MINUTES": "120", "PUBLIC_URL": url,
    "PASARELA": "stripe", "CORREO": "smtp",
    "KAFKA_BOOTSTRAP": "10.20.1.4:9092", "MONGO_DB": "lab_clinico",
    "REPL_INTERVALO": "1", "REPL_BACKOFF_SEGUNDOS": "2", "REPL_BACKOFF_MAX": "10",
    "NOTIF_INTERVALO": "1", "NOTIF_BACKOFF_SEGUNDOS": "2",
}
if previo.get("STRIPE_WEBHOOK_SECRET"):          # secreto del webhook de Stripe (creado por API): se conserva
    valores["STRIPE_WEBHOOK_SECRET"] = previo["STRIPE_WEBHOOK_SECRET"]
SALIDA.write_text("".join(f"{k}={v}\n" for k, v in valores.items()))
SALIDA.chmod(0o600)
print("azure.env generado:", ", ".join(valores))
