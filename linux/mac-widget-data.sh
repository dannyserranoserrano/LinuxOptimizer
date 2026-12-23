#!/usr/bin/env bash
# Datos para widget/paneles: discos configurados + memoria.
# Salida: DISK|<nombre>|<pct usado>|<libre>  y  MEM|<disponible GB>|<usada GB>
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
CONF="$ROOT/config/widget-disks.txt"

report_disk() {
  local path="$1"
  [ -e "$path" ] || return 0
  df -HT "$path" 2>/dev/null | awk -v n="$(basename "$path")" 'NR==2{
    gsub("%","",$6); printf "DISK|%s|%s|%s\n", n, $6, $5 }'
}

if [ -f "$CONF" ]; then
  while IFS= read -r path || [ -n "$path" ]; do
    [ -n "$path" ] && report_disk "$path"
  done < "$CONF"
else
  report_disk /
fi

# Memoria en GB decimales: disponible = MemAvailable
free -b 2>/dev/null | awk 'NR==2{
  printf "MEM|%.1f|%.1f\n", $7/1e9, ($2-$7)/1e9 }'
