#!/usr/bin/env bash
# Construye el paquete .deb de LinuxOptimizer.
# Uso: packaging/build-deb.sh [versión]
set -euo pipefail
umask 022
SRC="$(cd "$(dirname "$0")/.." && pwd)"
VER="${1:-1.0.0}"
MAINTAINER="${MAINTAINER:-LinuxOptimizer <maintainer@example.invalid>}"
PKG=linuxoptimizer
ARCH=all
BUILD="$SRC/build"
ROOT="$BUILD/${PKG}_${VER}_${ARCH}"
OUT="$SRC/dist/${PKG}_${VER}_${ARCH}.deb"

rm -rf "$BUILD"
mkdir -p "$ROOT/DEBIAN" \
         "$ROOT/usr/bin" \
         "$ROOT/usr/lib/$PKG"/{scripts,web,config,docs} \
         "$ROOT/usr/lib/systemd/user" \
         "$ROOT/usr/share/applications" \
         "$ROOT/usr/share/icons/hicolor/scalable/apps" \
         "$ROOT/usr/share/man/man1" \
         "$ROOT/usr/share/doc/$PKG"

# Programas
cp "$SRC"/linux/*.sh "$ROOT/usr/lib/$PKG/scripts/"
cp "$SRC"/web/server.py "$SRC"/web/index.html "$ROOT/usr/lib/$PKG/web/"
cp "$SRC"/config/macopt_widget.html "$SRC"/config/linuxoptimizer.svg "$ROOT/usr/lib/$PKG/config/"
cp "$SRC"/.env.example "$ROOT/usr/lib/$PKG/.env.example"
cp "$SRC"/*.md "$ROOT/usr/lib/$PKG/docs/"
cp "$SRC"/packaging/linuxoptimizer "$ROOT/usr/bin/linuxoptimizer"
chmod 755 "$ROOT/usr/bin/linuxoptimizer" "$ROOT/usr/lib/$PKG/scripts"/*.sh
chmod 644 "$ROOT/usr/lib/$PKG/web"/* "$ROOT/usr/lib/$PKG/config"/* "$ROOT/usr/lib/$PKG/docs"/*

# Unidades de usuario: mismas que la instalación manual, con rutas del paquete
for f in "$SRC"/systemd/*.service "$SRC"/systemd/*.timer; do
  sed -e "s|%h/LinuxOptimizer/scripts/|/usr/lib/$PKG/scripts/|g" \
      -e "s|%h/LinuxOptimizer/web/|/usr/lib/$PKG/web/|g" \
      -e "s|WorkingDirectory=%h/LinuxOptimizer|WorkingDirectory=/usr/lib/$PKG|g" \
      "$f" > "$ROOT/usr/lib/systemd/user/$(basename "$f")"
done

# Escritorio, icono y manual
cp "$SRC"/packaging/linuxoptimizer.desktop "$ROOT/usr/share/applications/"
cp "$SRC"/config/linuxoptimizer.svg "$ROOT/usr/share/icons/hicolor/scalable/apps/"
gzip -9n -c "$SRC"/packaging/linuxoptimizer.1 > "$ROOT/usr/share/man/man1/linuxoptimizer.1.gz"
gzip -9n -c "$SRC"/packaging/changelog > "$ROOT/usr/share/doc/$PKG/changelog.gz"

# Copyright
cat > "$ROOT/usr/share/doc/$PKG/copyright" <<'EOF'
Copyright (c) 2026 LinuxOptimizer contributors
Sin licencia especificada por el autor.
EOF

# Control
cat > "$ROOT/DEBIAN/control" <<EOF
Package: $PKG
Version: $VER
Section: admin
Priority: optional
Architecture: $ARCH
Depends: gawk, procps, psmisc, jq, curl, python3
Recommends: lm-sensors, smartmontools, fdupes, ncdu, rsync
Maintainer: $MAINTAINER
Description: Panel y herramientas de mantenimiento para Linux
 LinuxOptimizer reúne scripts de mantenimiento (discos, memoria, red,
 limpieza, duplicados, integridad...), un panel web con botones, un
 widget para PhoneBox y timers de systemd.
 .
 Tras instalar, ejecuta: linuxoptimizer setup
EOF

cat > "$ROOT/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "configure" ]; then
  echo "LinuxOptimizer instalado."
  echo "Ejecuta 'linuxoptimizer setup' como tu usuario para activar el panel y los timers."
fi
EOF
chmod 755 "$ROOT/DEBIAN/postinst"

mkdir -p "$(dirname "$OUT")"
dpkg-deb --build --root-owner-group "$ROOT" "$OUT"
echo "Paquete: $OUT"
