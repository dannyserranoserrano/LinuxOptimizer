#!/usr/bin/env bash
# Exporta los históricos de LinuxOptimizer a un CSV fechado en reports/.
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
REPORTS="$ROOT/reports"
mkdir -p "$REPORTS"
out="$REPORTS/export-history-$(date '+%Y%m%d-%H%M%S').csv"

{
  echo "tipo,fecha,valor"
  if [ -f "$REPORTS/disk-history.csv" ]; then
    awk -F, 'NF>=2 {print "disco_libre_pct,"$1","$2}' "$REPORTS/disk-history.csv"
  fi
} > "$out"

echo "Exportado: $out"
head -5 "$out"
