#!/usr/bin/env bash
# Levanta todo el entorno local. Crea .env con claves aleatorias si no existe.
# Uso: ./iniciar.sh        (otro puerto: LB_PUERTO=8090 ./iniciar.sh)
set -euo pipefail
cd "$(dirname "$0")"
PUERTO="${LB_PUERTO:-8080}"

command -v docker >/dev/null || { echo "Falta Docker."; exit 1; }
docker compose version >/dev/null 2>&1 || { echo "Falta Docker Compose v2."; exit 1; }
if (echo > "/dev/tcp/127.0.0.1/$PUERTO") 2>/dev/null; then
  echo "El puerto $PUERTO esta ocupado. Probá con: LB_PUERTO=8090 ./iniciar.sh"; exit 1
fi

aleatorio() { head -c 200 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c "$1"; }
if [ ! -f .env ]; then
  {
    echo "MSSQL_SA_PASSWORD=Lab!$(aleatorio 14)a1"
    echo "DB_PASSWORD=Lab!$(aleatorio 14)a1"
    echo "JWT_SECRET=$(aleatorio 48)"
  } > .env
  echo "Se creo .env con claves aleatorias."
fi

export LB_PUERTO="$PUERTO"
docker compose up -d --build

echo "Esperando a que la plataforma responda (puede tardar unos minutos)..."
for _ in $(seq 1 90); do
  if [ "$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PUERTO/health/db" || true)" = "200" ]; then
    echo
    echo "Listo."
    echo "  Portal del paciente : http://127.0.0.1:$PUERTO/"
    echo "  Panel del personal  : http://127.0.0.1:$PUERTO/personal/"
    echo "  SOAP (WSDL)         : http://127.0.0.1:$PUERTO/soap?wsdl"
    echo "  Usuarios de prueba  : paciente1@labclinico.test, medico1@labclinico.test, lab1@labclinico.test, admin@labclinico.test"
    echo "  Contrasena          : Lab2026!Prueba"
    exit 0
  fi
  printf '.'; sleep 5
done
echo
echo "Tarda mas de lo normal. Revisá el estado con: docker compose ps"
exit 1
