#!/usr/bin/env bash
# Retención de logs, reportes e históricos de LinuxOptimizer.
# Uso: mac-prune.sh   (lo llaman los demás scripts; nunca sale del árbol ~/LinuxOptimizer)
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
LOGS="$ROOT/logs"
REPORTS="$ROOT/reports"
KEEP_LOG_DAYS="${MACOPT_LOG_DAYS:-90}"
KEEP_REPORT_DAYS="${MACOPT_REPORT_DAYS:-180}"
CSV_MAX_LINES="${MACOPT_CSV_LINES:-10000}"

[ -d "$LOGS" ] || exit 0

# Logs antiguos
find "$LOGS" -maxdepth 1 -type f \( -name '*.log' -o -name '*.txt' \) \
  -mtime "+$KEEP_LOG_DAYS" -delete 2>/dev/null || true

# Reportes de auditoría antiguos
if [ -d "$REPORTS" ]; then
  find "$REPORTS" -maxdepth 1 -type f \( -name '*.txt' -o -name '*.md' \) \
    -mtime "+$KEEP_REPORT_DAYS" -delete 2>/dev/null || true
fi

# Recorta el histórico de disco si crece demasiado (se conservan las últimas muestras)
csv="$REPORTS/disk-history.csv"
if [ -f "$csv" ]; then
  n=$(wc -l < "$csv" 2>/dev/null || echo 0)
  if [ "$n" -gt "$CSV_MAX_LINES" ]; then
    tail -n "$CSV_MAX_LINES" "$csv" > "$csv.tmp" 2>/dev/null && mv "$csv.tmp" "$csv"
  fi
fi

exit 0
