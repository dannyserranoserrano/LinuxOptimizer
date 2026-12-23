#!/usr/bin/env bash
# Detecta temporales huérfanos en HOME y los pone en cuarentena (nunca los borra).
# Uso: mac-temp-files.sh [--apply] [días=7]
#   sin --apply: solo muestra lo que haría (dry-run)
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
APPLY=0
if [ "${1:-}" = "--apply" ]; then APPLY=1; shift; fi
DAYS="${1:-7}"
case "$DAYS" in ''|*[!0-9]*) echo "días debe ser un número" >&2; exit 2 ;; esac

LOG="$ROOT/logs/temp-files-$(date '+%Y%m%d-%H%M%S').log"
BACKUP="$ROOT/backups/temp-$(date '+%Y%m%d-%H%M%S')"
mkdir -p "$ROOT/logs"
log() { echo "$*" | tee -a "$LOG"; }

log "===== TEMPORALES HUÉRFANOS (> $DAYS días) $([ "$APPLY" -eq 1 ] && echo CUARENTENA || echo DRY-RUN) ====="

find "$HOME" -xdev -type f -mtime "+$DAYS" \
  \( -name '*.tmp' -o -name '*.temp' -o -name '*.swp' -o -name '*.swo' \
     -o -name '*~' -o -name '.DS_Store' -o -name '._*' \) \
  -not -path "$HOME/LinuxOptimizer/*" 2>/dev/null | while IFS= read -r f; do
    if [ "$APPLY" -eq 0 ]; then
      log "  [dry-run] movería: $f"
    else
      dest="$BACKUP/${f#$HOME/}"
      if mkdir -p "$(dirname "$dest")" && mv -- "$f" "$dest"; then
        log "  cuarentena: $f"
      else
        log "  ERROR al mover: $f"
      fi
    fi
  done

log "Log: $LOG"
[ "$APPLY" -eq 1 ] && log "Cuarentena: $BACKUP"
exit 0
