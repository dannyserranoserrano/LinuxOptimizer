#!/usr/bin/env bash
# Informe de memoria y, con --apply, liberación de cachés del kernel.
# Uso: mac-free-ram.sh [--apply]
#   --apply: sync + vaciar cachés (requiere la regla sudoers para tee drop_caches)
set -uo pipefail
APPLY=0
[ "${1:-}" = "--apply" ] && APPLY=1
section() { echo; echo "===== $* ====="; }

if [ "$APPLY" -eq 1 ]; then
  section "ANTES"
  free -h
  sync
  if printf '3' | sudo -n tee /proc/sys/vm/drop_caches >/dev/null 2>&1; then
    echo "Cachés del kernel liberadas."
  else
    echo "No se pudo: falta la regla sudoers para /usr/bin/tee /proc/sys/vm/drop_caches." >&2
    exit 1
  fi
  section "DESPUÉS"
  free -h
  echo
  echo "Nota: 'disponible' apenas cambia; se libera sobre todo la caché de ficheros."
  exit 0
fi

section "MEMORIA"
free -h

section "SWAP"
swapon --show 2>/dev/null || echo "(sin swap)"

section "TOP SWAP POR PROCESO"
awk '/^Name:/{n=$2} /^VmSwap:/{print $2, n}' /proc/[0-9]*/status 2>/dev/null | \
  sort -rn | head -12 | awk '{printf "%8.1f MB  %s\n", $1/1024, $2}'

section "TOP RAM POR PROCESO"
ps -eo pid=,%mem=,comm= --sort=-%mem 2>/dev/null | head -8

echo
echo "Para liberar cachés de verdad: $0 --apply"
echo "Normalmente NO conviene: la caché acelera el sistema y se reutiliza sola."
