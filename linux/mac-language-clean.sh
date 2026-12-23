#!/usr/bin/env bash
# Idiomas instalados y espacio que ocupan (solo lectura).
# No borra ficheros de paquetes a mano: propone localepurge, que sí es seguro.
set -uo pipefail
section() { echo; echo "===== $* ====="; }

section "LOCALES GENERADAS"
locale -a 2>/dev/null | head -20

section "PAQUETES DE IDIOMA (apt)"
dpkg -l 2>/dev/null | awk '/^ii/ && /language-pack|firefox-locale|thunderbird-locale|libreoffice-l10n/ {print $2, $3}' | head -30

section "TAMAÑO POR IDIOMA EN /usr/share/locale"
du -sh /usr/share/locale/* 2>/dev/null | sort -rh | head -15

echo
echo "Para limpiar de forma soportada: sudo apt install localepurge"
