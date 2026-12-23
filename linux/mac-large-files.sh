#!/usr/bin/env bash
# Busca archivos grandes en el disco raíz. Solo informa: no mueve ni borra nada
# (en un servidor, mover un fichero grande puede romper un servicio o una VM).
# Uso: mac-large-files.sh [tamaño mínimo, por defecto 500M]
set -uo pipefail
MIN="${1:-500M}"

case "$MIN" in
  *[MGmg]) ;;
  *[0-9]) MIN="${MIN}M" ;;
  *) echo "Uso: $0 [500M|1G|...]" >&2; exit 2 ;;
esac

echo "===== ARCHIVOS > $MIN EN / (solo lectura) ====="
find / -xdev -type f -size "+$MIN" -printf '%s\t%p\n' 2>/dev/null | \
  sort -rn | head -40 | \
  awk -F'\t' '{printf "%7.1f MB  %s\n", $1/1048576, $2}'
echo
echo "Para moverlos a mano, revisa antes que ningún servicio los use (por ejemplo, discos de VM)."
