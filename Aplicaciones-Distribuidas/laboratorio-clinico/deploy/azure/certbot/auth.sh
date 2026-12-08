#!/bin/bash
# Gancho de certbot (validacion DNS-01): publica el TXT de validacion en DuckDNS. Lee el token del .env de la VM sin imprimirlo.
set -euo pipefail
ENV=/home/azureuser/lab/.env
valor() { grep -E "^$1=" "$ENV" | head -1 | cut -d= -f2- | tr -d "\"' "; }
RESP=$(curl -s --max-time 20 "https://www.duckdns.org/update?domains=$(valor DUCKDNS_DOMINIO)&token=$(valor DUCKDNS_TOKEN)&txt=${CERTBOT_VALIDATION}")
[ "$RESP" = "OK" ] || { echo "DuckDNS no acepto el TXT (respuesta: $RESP)" >&2; exit 1; }
sleep 40    # propagacion del TXT
