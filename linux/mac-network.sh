#!/usr/bin/env bash
# Inventario de red: interfaces, rutas, puertos, DNS, conectividad y velocidad.
set -uo pipefail

section() { echo; echo "===== $* ====="; }

section "INTERFACES"
ip -br address 2>/dev/null || ip addr

section "RUTAS"
ip route 2>/dev/null || route -n

section "PUERTOS A LA ESCUCHA"
ss -tuln 2>/dev/null | head -40 || netstat -tuln 2>/dev/null | head -40

section "DNS"
resolvectl status 2>/dev/null | head -25 || cat /etc/resolv.conf

section "CONECTIVIDAD"
if ping -c 4 -W 2 1.1.1.1 2>/dev/null | tail -2; then :; else echo "sin ping a 1.1.1.1"; fi
gw=$(ip route 2>/dev/null | awk '/^default/{print $3; exit}')
if [ -n "$gw" ]; then ping -c 2 -W 2 "$gw" 2>/dev/null | tail -2 || true; fi

section "VELOCIDAD"
if command -v speedtest >/dev/null 2>&1; then
  speedtest --simple 2>/dev/null || echo "speedtest falló"
elif command -v speedtest-cli >/dev/null 2>&1; then
  speedtest-cli --simple 2>/dev/null || echo "speedtest-cli falló"
else
  echo "(speedtest no instalado; opcional: sudo apt install speedtest-cli)"
fi
