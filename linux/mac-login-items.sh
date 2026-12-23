#!/usr/bin/env bash
# Qué arranca solo: servicios systemd habilitados y entradas autostart del escritorio.
set -uo pipefail
section() { echo; echo "===== $* ====="; }

section "SERVICIOS DE SISTEMA HABILITADOS"
systemctl list-unit-files --state=enabled --type=service --no-pager 2>/dev/null | head -50

section "SERVICIOS DE USUARIO HABILITADOS"
systemctl --user list-unit-files --state=enabled --no-pager 2>/dev/null | head -30

section "AUTOSTART (escritorio)"
for d in /etc/xdg/autostart "$HOME/.config/autostart"; do
  [ -d "$d" ] || continue
  for f in "$d"/*.desktop; do
    [ -e "$f" ] || continue
    hidden=$(grep -m1 -E '^(Hidden|X-GNOME-Autostart-enabled)=' "$f" 2>/dev/null)
    name=$(grep -m1 '^Name=' "$f" | cut -d= -f2-)
    printf '%-40s %-10s %s\n' "${name:-$f}" "${hidden:-activo}" "$f"
  done
done
