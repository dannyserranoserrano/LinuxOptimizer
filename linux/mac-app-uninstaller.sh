#!/usr/bin/env bash
# Plan de desinstalación de una app/paquete. Por defecto NO ejecuta nada.
# Uso: mac-app-uninstaller.sh <paquete> [--apply]
set -uo pipefail
PKG="${1:-}"
APPLY=0
[ "${2:-}" = "--apply" ] && APPLY=1
[ -n "$PKG" ] || { echo "Uso: $0 <paquete> [--apply]" >&2; exit 2; }

if ! dpkg -s "$PKG" >/dev/null 2>&1; then
  echo "No es un paquete dpkg instalado: $PKG"
  if command -v snap >/dev/null 2>&1 && snap list "$PKG" >/dev/null 2>&1; then
    echo "Está como snap. Para quitarlo: sudo snap remove --purge $PKG"
  elif command -v flatpak >/dev/null 2>&1 && flatpak list --columns=application 2>/dev/null | grep -qix "$PKG"; then
    echo "Está como flatpak. Para quitarlo: flatpak uninstall --delete-data $PKG"
  fi
  exit 0
fi

echo "===== SIMULACIÓN DE PURGE: $PKG ====="
apt-get -s purge "$PKG" 2>/dev/null | tail -25

echo
echo "===== RESTOS EN HOME ====="
for d in "$HOME/.config/$PKG" "$HOME/.local/share/$PKG" "$HOME/.cache/$PKG"; do
  [ -e "$d" ] && du -sh "$d"
done

echo
if [ "$APPLY" -eq 1 ]; then
  echo "Ejecutando purge real (pedirá contraseña de sudo)..."
  sudo apt-get purge -y "$PKG"
else
  echo "Nada ejecutado. Para aplicarlo: sudo apt-get purge $PKG"
fi
