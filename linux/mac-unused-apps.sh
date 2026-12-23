#!/usr/bin/env bash
# Lista apps de escritorio y cuánto hace que no se usa su binario (solo lectura).
# Aviso: con relatime, el "último acceso" puede no ser exacto.
set -uo pipefail
echo "===== APPS DE ESCRITORIO (días desde último acceso) ====="
{
  find /usr/share/applications "$HOME/.local/share/applications" \
       /var/lib/flatpak/exports/share/applications \
       /snap/*/current/meta/gui -maxdepth 1 -name '*.desktop' 2>/dev/null
} | sort -u | while IFS= read -r d; do
    name=$(grep -m1 '^Name=' "$d" 2>/dev/null | cut -d= -f2-)
    exec=$(grep -m1 '^Exec=' "$d" 2>/dev/null | cut -d= -f2- | awk '{print $1}')
    [ -n "$exec" ] || continue
    bin=$(command -v "$exec" 2>/dev/null) || continue
    last=$(stat -c '%X' "$bin" 2>/dev/null) || continue
    days=$(( ( $(date +%s) - last ) / 86400 ))
    printf '%5s días  %-35s %s\n' "$days" "${name:-$exec}" "$d"
  done | sort -rn | head -40
echo
echo "Nada se ha tocado. Para desinstalar, usa el gestor de paquetes con cuidado."
