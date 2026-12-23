#!/usr/bin/env bash
# Agente LinuxOptimizer para Linux: orquesta las herramientas de ~/LinuxOptimizer/scripts.
# Uso: mac-optimizer-agent.sh <comando> [args]
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
SCRIPTS="$(cd "$(dirname "$0")" && pwd)"
LOGS="$ROOT/logs"; REPORTS="$ROOT/reports"
mkdir -p "$LOGS" "$REPORTS"
"$SCRIPTS/mac-prune.sh" 2>/dev/null || true
STAMP=$(date '+%Y%m%d-%H%M%S')
LOG="$LOGS/agent-$STAMP.log"
log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG"; }
section() { echo; echo "===== $* ====="; }
run() {
  local s="$SCRIPTS/$1"; shift
  if [ ! -x "$s" ]; then echo "Falta o no es ejecutable: $s" >&2; return 1; fi
  "$s" "$@"
}

status_cmd() {
  section "SISTEMA"
  hostname; uname -a; uptime
  section "DISCOS"
  df -H -x tmpfs -x devtmpfs | head -8
  section "MEMORIA"
  free -h
  section "TOP PROCESOS"
  run mac-heavy.sh 2>/dev/null | head -6 || ps -eo pid,%mem,comm --sort=-%mem | head -6
  section "SERVICIOS MACOPTIMIZER"
  systemctl --user list-timers 'macoptimizer-*' --no-pager 2>/dev/null || echo "(sin timers)"
}

audit_cmd() {
  section "AUDITORÍA"
  run mac-storage-health.sh 2>/dev/null | tee -a "$LOG"
  OUT="$REPORTS/audit-$STAMP.txt"
  cp "$LOG" "$OUT" 2>/dev/null && log "Reporte: $OUT"
}

optimize_cmd() {
  local dry=""
  [ "${1:-}" = "--dry-run" ] && dry="--dry-run"
  section "OPTIMIZAR $dry"
  run mac-cache-clean.sh $dry 2>&1 | tee -a "$LOG"
  if [ -z "$dry" ]; then
    run mac-storage-health.sh 2>&1 | tail -6 | tee -a "$LOG"
  fi
}

perms_cmd() {
  section "PERMISOS"
  for d in "$ROOT" "$SCRIPTS" "$ROOT/reports" "$ROOT/logs" "$ROOT/backups" "$ROOT/archive"; do
    [ -d "$d" ] && { [ -w "$d" ] && echo "OK   escritura: $d" || echo "FAIL sin escritura: $d"; }
  done
}

usage() {
  cat <<EOF
Uso: $0 {comando} [args]

  status | audit | report | optimize [--dry-run] | perms
  health | monthly | network | wifi | thermal | login-items | performance | free-ram
  large [mín] | suggest [días] [MB] | tree [ruta] [prof] | dups [ruta] [minKB]
  logs [list|follow|fichero] | export-history | export-report | prune
  dups-quarantine [ruta] [minKB]
  temp [--apply] [días] | unused-apps | integrity [manifiesto] [base]
  disks [status|mount|unmount|eject <dev>] | uninstall <paquete> [--apply]
  language | widget | ext | dashboard [--open]
EOF
}

cmd="${1:-help}"; shift || true
case "$cmd" in
  status) status_cmd ;;
  audit) audit_cmd ;;
  report) cat "$(ls -t "$REPORTS"/audit-* 2>/dev/null | head -1)" 2>/dev/null || echo "Sin reportes" ;;
  optimize) optimize_cmd "${1:-}" ;;
  perms) perms_cmd ;;
  health) run mac-storage-health.sh ;;
  monthly) run mac-clean-all.sh ;;
  network) run mac-network.sh ;;
  wifi) run mac-wifi.sh ;;
  thermal) run mac-thermal.sh ;;
  login-items) run mac-login-items.sh ;;
  performance) run mac-performance-profile.sh ;;
  free-ram) run mac-free-ram.sh ;;
  large|large-files) run mac-large-files.sh "$@" ;;
  suggest) run mac-suggest.sh "$@" ;;
  tree) run mac-disk-tree.sh "$@" ;;
  dups|duplicates) run mac-duplicates.sh "$@" ;;
  dups-quarantine) run mac-duplicates.sh --quarantine "$@" ;;
  prune) run mac-prune.sh ;;
  logs) run mac-logs.sh "$@" ;;
  export-history) run mac-export-history.sh ;;
  export-report) run mac-export-report.sh ;;
  temp) run mac-temp-files.sh "$@" ;;
  unused-apps) run mac-unused-apps.sh ;;
  integrity) run mac-integrity-check.sh "$@" ;;
  disks) run mac-disks.sh "$@" ;;
  uninstall) run mac-app-uninstaller.sh "$@" ;;
  language) run mac-language-clean.sh ;;
  widget) run mac-widget-data.sh ;;
  ext) run mac-ext-path.sh ;;
  dashboard) run mac-dashboard.sh "$@" ;;
  help|-h|--help) usage ;;
  *) usage; exit 2 ;;
esac
