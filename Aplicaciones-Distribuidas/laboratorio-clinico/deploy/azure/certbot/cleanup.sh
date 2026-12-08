#!/bin/bash
# Gancho de certbot: borra el TXT de validacion.
set -euo pipefail
ENV=/home/azureuser/lab/.env
valor() { grep -E "^$1=" "$ENV" | head -1 | cut -d= -f2- | tr -d "\"' "; }
curl -s --max-time 20 "https://www.duckdns.org/update?domains=$(valor DUCKDNS_DOMINIO)&token=$(valor DUCKDNS_TOKEN)&txt=removed&clear=true" >/dev/null || true
