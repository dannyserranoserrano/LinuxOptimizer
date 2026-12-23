#!/usr/bin/env bash
# Perfil de rendimiento actual (solo lectura).
set -uo pipefail
section() { echo; echo "===== $* ====="; }

section "GOBERNADOR DE CPU"
for f in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
  [ -r "$f" ] && cat "$f"
done 2>/dev/null | sort | uniq -c || echo "(sin cpufreq)"

section "FRECUENCIAS"
if command -v cpupower >/dev/null 2>&1; then
  cpupower frequency-info 2>/dev/null | head -15
else
  grep -E '^cpu MHz' /proc/cpuinfo 2>/dev/null | head -4 || echo "(no disponible)"
fi

section "PERFIL DE ENERGÍA"
if command -v powerprofilesctl >/dev/null 2>&1; then
  powerprofilesctl get 2>/dev/null
else
  echo "(power-profiles-daemon no disponible)"
fi

section "CARGA"
uptime

echo
echo "Para cambiar el gobernador (root), por ejemplo:"
echo "  echo performance | sudo tee /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor"
