#!/usr/bin/env bash
# Publica discos, memoria y swap en el panel PhoneBox (/api/push/<clave>).
# Lo ejecuta el timer macoptimizer-widget.timer cada 10 minutos.
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
DIR="$(cd "$(dirname "$0")" && pwd)"
PB="${PHONEBOX_URL:-http://127.0.0.1:8765}"

command -v jq >/dev/null 2>&1 || { echo "jq no instalado" >&2; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "curl no instalado" >&2; exit 1; }

push() {
  local key="$1" body="$2"
  curl -s -m 5 -o /dev/null -X POST -H 'Content-Type: application/json' \
    --data "$body" "$PB/api/push/$key" || echo "fallo publicando $key" >&2
}

# Claves clásicas (compatibilidad con widgets anteriores)
while IFS='|' read -r kind a b c; do
  case "$kind" in
    DISK) push "macopt-disk" "$(jq -nc --arg v "$b%" --arg s "$c libres · $a" '{value:$v,unit:"",sub:$s}')" ;;
    MEM)  push "macopt-mem"  "$(jq -nc --arg v "${a}G" --arg s "${b}G usada" '{value:$v,unit:"",sub:$s}')" ;;
  esac
done < <("$DIR/mac-widget-data.sh")

# Discos reales montados (sin tmpfs, squashfs, overlay ni loop)
disks=$(df -hP -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null | awk '
  NR>1 && $1 !~ /^\/dev\/loop/ {
    size=$2; avail=$4; pct=$5; $1=$2=$3=$4=$5=""; sub(/^ +/,"");
    printf "%s\t%s\t%s\t%s\n", $0, pct, avail, size
  }' | sort -u -k1,1 | jq -R -s '
    split("\n") | map(select(length > 0) | split("\t") |
    {name: .[0], pct: (.[1] | gsub("%"; "") | tonumber), free: .[2], size: .[3]}) | .[0:5]')
push "macopt-disks" "$(jq -nc --argjson items "$disks" '{items:$items}')"

# Memoria y swap en bytes
read -r mt mu ma st su < <(free -b | awk 'NR==2{t=$2;u=$3;a=$7} NR==3{st=$2;su=$3} END{print t,u,a,st,su}')
push "macopt-ram" "$(jq -nc \
  --argjson total "${mt:-0}" --argjson used "${mu:-0}" --argjson avail "${ma:-0}" \
  --argjson swapTotal "${st:-0}" --argjson swapUsed "${su:-0}" \
  '{total:$total,used:$used,avail:$avail,swapTotal:$swapTotal,swapUsed:$swapUsed}')"

# Última acción ejecutada desde el panel (si la hay)
last="$ROOT/reports/last-action.txt"
if [ -f "$last" ]; then
  IFS='|' read -r when action res dur < "$last"
  push "macopt-last" "$(jq -nc --arg t "$when" --arg a "$action" \
    --arg r "$res" --arg d "$dur" '{time:$t,action:$a,result:$r,duration:$d}')"
fi

echo "widget LinuxOptimizer publicado en $PB"
