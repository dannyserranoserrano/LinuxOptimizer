#!/usr/bin/env bash
# Temperatura, carga del sistema y procesos que más CPU consumen.
set -uo pipefail

section() { echo; echo "===== $* ====="; }

section "SENSORES"
if command -v sensors >/dev/null 2>&1; then
  sensors 2>/dev/null | head -40
else
  echo "(lm-sensors no instalado; leyendo /sys/class/thermal)"
  for z in /sys/class/thermal/thermal_zone*; do
    [ -r "$z/temp" ] || continue
    printf '%s: %s°C\n' "$(cat "$z/type" 2>/dev/null)" "$(( $(cat "$z/temp") / 1000 ))"
  done
fi

section "CARGA"
uptime
cat /proc/loadavg 2>/dev/null

section "TOP PROCESOS POR CPU"
ps -eo pid=,%cpu=,comm= --sort=-%cpu 2>/dev/null | head -12 | \
  awk '{printf "%s|%s|%s\n", $1, $2, $3}'

section "FRECUENCIAS"
grep -E '^cpu MHz' /proc/cpuinfo 2>/dev/null | head -4 || echo "(no disponible)"
