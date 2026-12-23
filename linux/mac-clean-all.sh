#!/usr/bin/env bash
# Limpieza total en Linux: cachés + verificación de salud.
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
LOG="$ROOT/logs/clean-all-$(date '+%Y%m%d-%H%M%S').log"
DIR="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$ROOT/logs"

echo "===== LIMPIEZA TOTAL =====" | tee -a "$LOG"
echo "1/3 Cachés..." | tee -a "$LOG"
"$DIR/mac-cache-clean.sh" 2>&1 | tail -3 | tee -a "$LOG"
echo "2/3 Verificando salud..." | tee -a "$LOG"
"$DIR/mac-storage-health.sh" 2>&1 | tail -8 | tee -a "$LOG"
echo "3/3 Fin" | tee -a "$LOG"
df -H / | tail -1 | tee -a "$LOG"
