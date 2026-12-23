#!/usr/bin/env bash
# Devuelve la ruta del volumen que contiene LinuxOptimizer/archive.
# En Linux busca en los puntos de montaje habituales; MACOPT_ARCHIVE manda si está definida.
set -uo pipefail

if [ -n "${MACOPT_ARCHIVE:-}" ] && [ -d "$MACOPT_ARCHIVE" ]; then
  echo "$MACOPT_ARCHIVE"; exit 0
fi

for base in /media /mnt /run/media /Volumes; do
  [ -d "$base" ] || continue
  if command -v findmnt >/dev/null 2>&1; then
    while IFS= read -r m; do
      [ -d "$m/LinuxOptimizer/archive" ] && { echo "$m"; exit 0; }
    done < <(findmnt -rn -o TARGET | grep "^$base")
  else
    while IFS= read -r m; do
      [ -d "$m/LinuxOptimizer/archive" ] && { echo "$m"; exit 0; }
    done < <(find "$base" -maxdepth 2 -type d -name LinuxOptimizer 2>/dev/null | sed 's|/LinuxOptimizer$||')
  fi
done

echo "$HOME/LinuxOptimizer"   # fallback local
