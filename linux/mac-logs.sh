#!/usr/bin/env bash
# Visor de logs de LinuxOptimizer.
# Uso: mac-logs.sh [list | follow | <nombre-de-log> [líneas]]
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
LOGS="$ROOT/logs"

[ -d "$LOGS" ] || { echo "No hay logs todavía en $LOGS"; exit 0; }

case "${1:-list}" in
  list|ls)
    echo "===== LOGS (más recientes primero) ====="
    ls -lt "$LOGS" | head -20
    ;;
  follow|tail)
    last=$(ls -t "$LOGS"/*.log 2>/dev/null | head -1)
    [ -n "$last" ] || { echo "No hay ningún .log"; exit 0; }
    echo "Siguiendo: $last  (Ctrl+C para salir)"
    tail -f "$last"
    ;;
  -h|--help|help)
    echo "Uso: $0 [list | follow | <nombre-de-log> [líneas]]"
    ;;
  *)
    f="$LOGS/$1"
    [ -f "$f" ] || { echo "No existe: $f" >&2; exit 2; }
    tail -n "${2:-50}" "$f"
    ;;
esac
