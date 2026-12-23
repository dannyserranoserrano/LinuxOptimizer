#!/usr/bin/env bash
# Estado del Wi-Fi (solo lectura). Las contraseñas guardadas requieren sudo y no se muestran.
set -uo pipefail
section() { echo; echo "===== $* ====="; }

section "INTERFAZ WI-FI"
iw dev 2>/dev/null || echo "(sin iw o sin interfaz Wi-Fi)"

section "RED ACTUAL"
nmcli -t -f ACTIVE,SSID,SIGNAL,CHAN dev wifi 2>/dev/null | grep '^yes' | head -3 || echo "(sin nmcli)"

section "REDES VISIBLES (por señal)"
nmcli -t -f SSID,SIGNAL,CHAN dev wifi list 2>/dev/null | sort -t: -k2 -rn | head -10

section "CONEXIONES GUARDADAS"
nmcli -t -f NAME,TYPE,DEVICE connection show 2>/dev/null | head -20

echo
echo "(Contraseña guardada: sudo nmcli -s -g 802-11-wireless-security.psk connection show \"SSID\")"
