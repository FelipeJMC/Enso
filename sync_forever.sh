#!/bin/sh
# Copia Enso de Retail a WoW Forever (mismo código; el addon detecta el juego).
# Uso: sh sync_forever.sh
SRC="$(dirname "$0")"
DST="$SRC/../../../../_forever_/Interface/AddOns/Enso"
mkdir -p "$DST"
rsync -a --delete --exclude 'sync_forever.sh' --exclude 'PROGRESO.md' --exclude '.git' --exclude '.superpowers' --exclude '.gitignore' "$SRC/" "$DST/"
echo "Enso copiado a Forever: $DST"
