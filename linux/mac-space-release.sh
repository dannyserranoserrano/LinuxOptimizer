#!/usr/bin/env bash
# Libera espacio: poda de logs/reportes + limpieza de cachés + resumen del disco.
# Uso: mac-space-release.sh [--dry-run]
set -uo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"

echo "===== LIBERAR ESPACIO ====="
echo "-- 1/3 Poda de logs y reportes --"
"$DIR/mac-prune.sh" 2>/dev/null || true
echo "  hecho"
echo "-- 2/3 Limpieza de cachés --"
"$DIR/mac-cache-clean.sh" "${1:-}"
echo "-- 3/3 Disco después --"
df -h / | awk 'NR==1 || NR==2'
