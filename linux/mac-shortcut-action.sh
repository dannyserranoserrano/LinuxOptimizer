#!/usr/bin/env bash
# Ejecuta una acción del panel, avisa en el PC y en el móvil, y deja constancia.
# Uso: mac-shortcut-action.sh <cache|space|ram>
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
DIR="$(cd "$(dirname "$0")" && pwd)"
ACTION="${1:-}"
STAMP=$(date '+%Y%m%d-%H%M%S')
LOG="$ROOT/logs/action-$STAMP.log"
PB="${PHONEBOX_URL:-http://127.0.0.1:8765}"
mkdir -p "$ROOT/logs" "$ROOT/reports"

case "$ACTION" in
  cache) NAME="Limpiar caché";   set -- "$DIR/mac-cache-clean.sh" ;;
  space) NAME="Liberar espacio"; set -- "$DIR/mac-space-release.sh" ;;
  ram)   NAME="Liberar RAM";     set -- "$DIR/mac-free-ram.sh" --apply ;;
  *) echo "Uso: $0 <cache|space|ram>" >&2; exit 2 ;;
esac

# Aviso en el escritorio del servidor (si hay sesión gráfica)
pc_notify() {
  local urgency="$1" text="$2" ttl="${3:-8000}"
  command -v notify-send >/dev/null 2>&1 || return 0
  DISPLAY="${DISPLAY:-:0}" \
  DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$(id -u)/bus}" \
  XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}" \
    notify-send -t "$ttl" -u "$urgency" -a LinuxOptimizer -i linuxoptimizer "LinuxOptimizer" "$text" 2>/dev/null || true
}

# Aviso en el panel del móvil
phone_notify() {
  local level="$1" text="$2"
  command -v jq >/dev/null 2>&1 && command -v curl >/dev/null 2>&1 || return 0
  curl -s -m 5 -o /dev/null -X POST -H 'Content-Type: application/json' \
    --data "$(jq -nc --arg t "LinuxOptimizer" --arg x "$text" --arg l "$level" \
      '{title:$t,text:$x,level:$l,vibrate:true,sound:true,seconds:6}')" \
    "$PB/api/notify" 2>/dev/null || true
}

record() {
  printf '%s|%s|%s|%s\n' "$(date '+%F %T')" "$ACTION" "$1" "${2:-}" > "$ROOT/reports/last-action.txt"
  [ -n "${2:-}" ] && printf '%s|%s|%s|%s\n' "$(date '+%F %T')" "$ACTION" "$1" "$2" >> "$ROOT/reports/actions.csv"
  "$DIR/macopt-widget-push.sh" >/dev/null 2>&1 || true
}

mem_kb() { awk -v k="$1" '$1==k":"{print $2+0}' /proc/meminfo; }
ram_free_mb() { free -m | awk 'NR==2{print $4}'; }
disk_avail_b() { df -B1 --output=avail / 2>/dev/null | tail -1 | tr -d ' '; }

record "EN CURSO"
pc_notify normal "$NAME: en curso…" 4000
phone_notify info "$NAME: en curso…"

start=$(date +%s)
b_disk=$(disk_avail_b); b_cache=$(mem_kb Cached); b_free=$(ram_free_mb)
"$@" > "$LOG" 2>&1
code=$?
dur="$(( $(date +%s) - start ))s"
a_disk=$(disk_avail_b); a_cache=$(mem_kb Cached); a_free=$(ram_free_mb)

if [ "$ACTION" = "ram" ]; then
  DETAIL=$(printf 'RAM libre %+d MB · caché %+d MB' "$(( a_free - b_free ))" "$(( (b_cache - a_cache) / 1024 ))")
else
  DETAIL=$(printf 'espacio libre %+d MB' "$(( (a_disk - b_disk) / 1048576 ))")
fi

if [ "$code" -eq 0 ]; then
  record "OK" "$dur"
  pc_notify normal "$NAME: hecho en $dur · $DETAIL" 10000
  phone_notify ok "$NAME: hecho en $dur · $DETAIL"
else
  record "FAIL($code)" "$dur"
  pc_notify critical "$NAME: falló (código $code) · ver $LOG" 0
  phone_notify error "$NAME: falló (código $code, $dur)"
fi
exit "$code"
