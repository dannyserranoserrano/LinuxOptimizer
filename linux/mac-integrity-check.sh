#!/usr/bin/env bash
# Verifica un manifiesto sha256. No modifica nada.
# Uso: mac-integrity-check.sh [manifiesto] [directorio-base]
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
MAN="${1:-$ROOT/config/manifest.sha256}"
BASE="${2:-$PWD}"

if [ ! -f "$MAN" ]; then
  echo "No hay manifiesto: $MAN"
  echo
  echo "Créalo así, desde el directorio que quieras vigilar:"
  echo "  find . -type f -print0 | sort -z | xargs -0 sha256sum > ~/LinuxOptimizer/config/manifest.sha256"
  exit 0
fi

cd "$BASE" || { echo "No existe el directorio base: $BASE" >&2; exit 2; }
total=$(wc -l < "$MAN")
if sha256sum -c --quiet "$MAN"; then
  echo "OK: $total ficheros coinciden con el manifiesto."
else
  echo "FAIL: hay ficheros que no coinciden o faltan (ver líneas anteriores)." >&2
  exit 1
fi
