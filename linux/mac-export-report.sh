#!/usr/bin/env bash
# Genera un informe Markdown (y PDF si hay pandoc) en reports/.
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
REPORTS="$ROOT/reports"
mkdir -p "$REPORTS"
"$(dirname "$0")/mac-prune.sh" 2>/dev/null || true
md="$REPORTS/reporte-$(date '+%Y%m%d-%H%M%S').md"

{
  echo "# Informe LinuxOptimizer - $(date '+%F %T')"
  echo
  echo "## Sistema"
  echo '```'
  hostname; uname -a; uptime
  echo '```'
  echo "## Discos"
  echo '```'; df -h -x tmpfs -x devtmpfs 2>/dev/null; echo '```'
  echo "## Memoria y swap"
  echo '```'; free -h; swapon --show 2>/dev/null; echo '```'
  echo "## Últimos logs"
  echo '```'; ls -lt "$ROOT/logs" 2>/dev/null | head -10; echo '```'
  echo "## Última auditoría"
  last=$(ls -t "$REPORTS"/audit-* 2>/dev/null | head -1)
  if [ -n "$last" ]; then
    echo "Fichero: \`$last\`"
    echo '```'; tail -40 "$last"; echo '```'
  else
    echo "Sin auditorías todavía."
  fi
} > "$md"

echo "Markdown: $md"
if command -v pandoc >/dev/null 2>&1; then
  pandoc "$md" -o "${md%.md}.pdf" 2>/dev/null && echo "PDF: ${md%.md}.pdf" || echo "(pandoc falló; queda el Markdown)"
else
  echo "(pandoc no instalado: solo Markdown)"
fi
