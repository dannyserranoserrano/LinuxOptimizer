#!/usr/bin/env bash
# Sugerencias de limpieza: ficheros grandes de HOME sin usar en N días.
# Uso: mac-suggest.sh [días=180] [MB=100]
set -uo pipefail
DAYS="${1:-180}"
MINMB="${2:-100}"

case "$DAYS" in ''|*[!0-9]*) echo "días debe ser un número" >&2; exit 2 ;; esac
case "$MINMB" in ''|*[!0-9]*) echo "MB debe ser un número" >&2; exit 2 ;; esac

echo "===== SUGERENCIAS: > ${MINMB} MB y sin acceso desde hace ${DAYS} días ====="
echo "(se excluyen cachés, node_modules, .git, snap y backups)"
echo

find "$HOME" -xdev -type f -mtime "+$DAYS" -size "+${MINMB}M" \
  \( -path "$HOME/.cache" -o -path "$HOME/.npm" -o -path "$HOME/.yarn" \
     -o -path "$HOME/snap" -o -path "$HOME/LinuxOptimizer/backups" \
     -o -name node_modules -o -name .git \) -prune -o \
  -type f -printf '%s\t%TY-%Tm-%Td\t%p\n' 2>/dev/null | \
  sort -rn | head -30 | \
  awk -F'\t' '{printf "%8.1f MB  %s  %s\n", $1/1048576, $2, $3}'

echo
echo "Nada se ha borrado. Decide tú qué sobra."
