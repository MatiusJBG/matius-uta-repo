#!/usr/bin/env bash
# Compila las dos aplicaciones y las copia a web/ para que Nginx las sirva:
#   portal del paciente (Flutter)  ->  web/portal   (se sirve en /)
#   panel del personal (Angular)   ->  web/panel    (se sirve en /personal/)
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
export PATH="$HOME/development/flutter/bin:$PATH"

echo "[web] Flutter (portal del paciente)"
(cd "$RAIZ/apps/portal_paciente" && flutter build web --release)
rm -rf "$RAIZ/web/portal" && mkdir -p "$RAIZ/web/portal"
cp -r "$RAIZ/apps/portal_paciente/build/web/." "$RAIZ/web/portal/"

echo "[web] Angular (panel del personal)"
(cd "$RAIZ/apps/panel_personal" && npx ng build --base-href /personal/)
rm -rf "$RAIZ/web/panel" && mkdir -p "$RAIZ/web/panel"
cp -r "$RAIZ/apps/panel_personal/dist/panel_personal/browser/." "$RAIZ/web/panel/"
echo "[web] listo: web/portal y web/panel"
