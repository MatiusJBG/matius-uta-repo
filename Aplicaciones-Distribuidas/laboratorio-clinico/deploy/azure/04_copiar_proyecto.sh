#!/usr/bin/env bash
# Copia el proyecto a las dos VMs (sin .env, sin pruebas ni evidencias). El .env lo copia el usuario aparte.
# Uso: deploy/azure/04_copiar_proyecto.sh   (desde la raiz del proyecto)
set -euo pipefail
IP="${1:-20.206.88.114}"; CLAVE="$(pwd)/deploy/azure/clave_vm"
for N in 1 2; do
  echo "== vm$N"
  rsync -az --delete -e "ssh -i $CLAVE -p 220$N -o StrictHostKeyChecking=accept-new" \
    --include='deploy/azure/azure.env' --exclude='.env' --exclude='.env.*' --exclude='.venv' --exclude='evidencias' --exclude='tests' \
    --exclude='loadtest' --exclude='apps' --exclude='docs' --exclude='odd' --exclude='node_modules' --exclude='deploy/azure/clave_*' \
    --exclude='*.pdf' --exclude='__pycache__' ./ "azureuser@$IP:/home/azureuser/lab/"
  scp -q -i "$CLAVE" -P 220$N deploy/azure/azure.env "azureuser@$IP:/home/azureuser/lab/azure.env"
done
echo "Proyecto copiado."
