#!/bin/sh
# Copia HardwareUI de Retail a WoW Forever (mismo código; el addon detecta el juego).
# Uso: sh sync_forever.sh
SRC="$(dirname "$0")"
DST="$SRC/../../../../_forever_/Interface/AddOns/HardwareUI"
mkdir -p "$DST"
rsync -a --delete --exclude 'sync_forever.sh' --exclude 'PROGRESO.md' --exclude '.git' --exclude '.gitignore' "$SRC/" "$DST/"
echo "HardwareUI copiado a Forever: $DST"
