#!/usr/bin/env bash
# Duplicados por tamaño + hash. Formato: DUP|<MB>|<ruta1>|<ruta2>|...
# Uso: mac-duplicates.sh [ruta=HOME] [minKB=1024] [--quarantine]
#   --quarantine: mueve los duplicados (conserva el primero) a backups/, no borra.
set -uo pipefail
# fdupes/ncdu pueden estar instalados en ~/.local/bin (sin sudo)
PATH="$HOME/.local/bin:$PATH"
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"

QUAR=0
args=()
for a in "$@"; do
  if [ "$a" = "--quarantine" ]; then QUAR=1; else args+=("$a"); fi
done
BASE="${args[0]:-$HOME}"
MINKB="${args[1]:-1024}"

[ -d "$BASE" ] || { echo "No existe: $BASE" >&2; exit 2; }
case "$MINKB" in ''|*[!0-9]*) echo "minKB debe ser un número" >&2; exit 2 ;; esac
BASE=$(cd "$BASE" && pwd)

echo "===== DUPLICADOS EN $BASE (>= ${MINKB} KB) =====" >&2

find_dups() {
  if command -v fdupes >/dev/null 2>&1; then
    fdupes -r -S "$BASE" 2>/dev/null | awk '
      /bytes? each:/ {
        if (n > 1) { printf "DUP|%.0f", size/1048576; for (i=1;i<=n;i++) printf "|%s", p[i]; printf "\n" }
        size=$1; n=0; next
      }
      /^$/ {
        if (n > 1) { printf "DUP|%.0f", size/1048576; for (i=1;i<=n;i++) printf "|%s", p[i]; printf "\n" }
        n=0; next
      }
      { p[++n]=$0 }
      END { if (n > 1) { printf "DUP|%.0f", size/1048576; for (i=1;i<=n;i++) printf "|%s", p[i]; printf "\n" } }'
    return 0
  fi

  # Sin fdupes: candidatos = ficheros que comparten tamaño exacto, luego hash
  local cand; cand=$(mktemp)
  find "$BASE" -xdev -type f -size +"$((MINKB - 1))"k -printf '%s %p\n' 2>/dev/null | sort -n | \
    awk '{ sz=$1; $1=""; sub(/^ /,""); if (sz==prev) { if (!shown) { print prevp; shown=1 } print $0 } else shown=0; prev=sz; prevp=$0 }' > "$cand"
  while IFS= read -r f; do
    [ -f "$f" ] || continue
    printf '%s\t%s\t%s\n' "$(sha256sum -- "$f" 2>/dev/null | cut -d' ' -f1)" "$(stat -c %s -- "$f" 2>/dev/null)" "$f"
  done < "$cand" | sort | awk -F'\t' '
    $1 != prev {
      if (n > 1) { printf "DUP|%.0f", sz/1048576; for (i=1;i<=n;i++) printf "|%s", p[i]; printf "\n" }
      n=0; prev=$1; sz=$2
    }
    { p[++n]=$3 }
    END { if (n > 1) { printf "DUP|%.0f", sz/1048576; for (i=1;i<=n;i++) printf "|%s", p[i]; printf "\n" } }'
  rm -f "$cand"
}

LINES=$(find_dups)

if [ "$QUAR" -eq 0 ]; then
  [ -n "$LINES" ] && printf '%s\n' "$LINES"
  command -v fdupes >/dev/null 2>&1 || echo "(instala fdupes para una búsqueda más rápida)" >&2
  exit 0
fi

STAMP=$(date '+%Y%m%d-%H%M%S')
BACKUP="$ROOT/backups/dups-$STAMP"
LOG="$ROOT/logs/dups-$STAMP.log"
mkdir -p "$BACKUP" "$ROOT/logs"
moved=0

while IFS= read -r line; do
  [ -n "$line" ] || continue
  IFS='|' read -r -a p <<< "$line"
  [ "${#p[@]}" -ge 4 ] || continue
  keep="${p[2]}"
  for ((i=3; i<${#p[@]}; i++)); do
    f="${p[$i]}"
    [ -f "$f" ] || continue
    case "$f" in "$ROOT"/*) continue ;; esac
    if [ -f "$keep" ] && [ "$(stat -c %i -- "$f" 2>/dev/null)" = "$(stat -c %i -- "$keep" 2>/dev/null)" ]; then
      continue   # hardlink: no ocupa más, no se toca
    fi
    dest="$BACKUP/${f#/}"
    if mkdir -p "$(dirname "$dest")" && mv -- "$f" "$dest"; then
      echo "cuarentena: $f" | tee -a "$LOG"
      moved=$((moved+1))
    fi
  done
done < <(printf '%s\n' "$LINES")

echo "Movidos a cuarentena: $moved fichero(s)"
echo "Cuarentena: $BACKUP"
echo "Log: $LOG"
