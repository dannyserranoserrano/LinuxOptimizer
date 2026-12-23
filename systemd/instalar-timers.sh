#!/usr/bin/env bash
# Instala los timers de usuario de LinuxOptimizer (sin sudo).
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/.config/systemd/user"
mkdir -p "$DEST"
cp "$SRC"/macoptimizer-*.service "$SRC"/macoptimizer-*.timer "$DEST/"
systemctl --user daemon-reload
for t in health audit monthly widget; do
  systemctl --user enable --now "macoptimizer-$t.timer"
done
systemctl --user list-timers 'macoptimizer-*'
echo "Timers instalados. Para que sigan activos sin sesión: sudo loginctl enable-linger $USER"
