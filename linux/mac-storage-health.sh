#!/usr/bin/env bash
# Monitor de salud de almacenamiento para Ubuntu Server.
# Registra histórico en reports/disk-history.csv (formato: fecha,%libre).
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
REPORTS="$ROOT/reports"
mkdir -p "$REPORTS"
"$(dirname "$0")/mac-prune.sh" 2>/dev/null || true

stamp=$(date '+%F %T')
echo "===== SALUD DE ALMACENAMIENTO ($stamp) ====="

echo
echo "-- Disco raíz --"
df -H / | awk 'NR==1 || NR==2'

echo
echo "-- Todos los sistemas de archivos --"
df -H -x tmpfs -x devtmpfs -x squashfs 2>/dev/null

echo
echo "-- Volúmenes --"
lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINTS 2>/dev/null

echo
echo "-- Archivos grandes (>1G) en / --"
find / -xdev -type f -size +1G 2>/dev/null | head -10

echo
echo "-- Symlinks rotos en HOME --"
find "$HOME" -xtype l 2>/dev/null | head -10

echo
echo "-- Inodos --"
df -i / | awk 'NR==1 || NR==2'

pct_free=$(df / | awk 'NR==2{p=$5; gsub("%","",p); print 100-p}')
echo "$(date '+%F'),$pct_free" >> "$REPORTS/disk-history.csv"

echo
echo "-- Salud SMART (requiere root) --"
SMARTCTL=$(command -v smartctl 2>/dev/null || echo /usr/sbin/smartctl)
if [ -x "$SMARTCTL" ]; then
  for d in $(lsblk -dno NAME,TYPE 2>/dev/null | awk '$2=="disk"{print "/dev/"$1}' | head -6); do
    echo "· $d"
    sudo -n "$SMARTCTL" -H "$d" 2>/dev/null | grep -E 'SMART overall-health|SMART Health Status|result' \
      || echo "  (sin datos: smartctl necesita permiso; a mano: sudo smartctl -H $d)"
  done
else
  echo "(smartmontools no instalado)"
fi

echo
echo "-- Memoria --"
free -h 2>/dev/null || cat /proc/meminfo | head -5

echo
echo "Histórico: $REPORTS/disk-history.csv (última muestra: ${pct_free}% libre)"
