#!/usr/bin/env bash
# Árbol de uso de disco por tamaños.
# Uso: mac-disk-tree.sh [ruta=HOME] [profundidad=3]
set -uo pipefail
PATH_TO="${1:-$HOME}"
DEPTH="${2:-3}"

[ -d "$PATH_TO" ] || { echo "No existe: $PATH_TO" >&2; exit 2; }
case "$DEPTH" in ''|*[!0-9]*) echo "profundidad debe ser un número" >&2; exit 2 ;; esac

echo "===== USO DE DISCO: $PATH_TO (profundidad $DEPTH) ====="
du -hx --max-depth="$DEPTH" "$PATH_TO" 2>/dev/null | sort -h | tail -30
echo
echo "Interactivo equivalente: ncdu $PATH_TO  (si está instalado)"
