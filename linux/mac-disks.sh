#!/usr/bin/env bash
# Discos: estado y acciones explícitas de montaje/expulsión (sin sudo, con udisksctl).
# Uso: mac-disks.sh [status | mount <dev> | unmount <dev> | eject <dev>]
set -uo pipefail

case "${1:-status}" in
  status)
    echo "===== BLOQUES ====="
    lsblk -o NAME,SIZE,FSTYPE,LABEL,UUID,MOUNTPOINTS 2>/dev/null || lsblk
    echo
    echo "===== MONTADOS ====="
    df -h -x tmpfs -x devtmpfs 2>/dev/null
    echo
    echo "===== USB RECIENTE ====="
    journalctl -k --no-pager -n 30 2>/dev/null | grep -i usb | tail -5 || true
    ;;
  mount)
    dev="${2:-}"; [ -b "$dev" ] || { echo "Uso: $0 mount /dev/sdX" >&2; exit 2; }
    udisksctl mount -b "$dev"
    ;;
  unmount)
    dev="${2:-}"; [ -b "$dev" ] || { echo "Uso: $0 unmount /dev/sdX" >&2; exit 2; }
    udisksctl unmount -b "$dev"
    ;;
  eject)
    dev="${2:-}"; [ -b "$dev" ] || { echo "Uso: $0 eject /dev/sdX" >&2; exit 2; }
    udisksctl unmount -b "$dev" 2>/dev/null || true
    udisksctl power-off -b "$dev"
    ;;
  *)
    echo "Uso: $0 [status | mount <dev> | unmount <dev> | eject <dev>]" >&2
    exit 2
    ;;
esac
