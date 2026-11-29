#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

VERSION="${1:-0.2.0}"
VERSION="${VERSION#v}"

echo "==> Building release binary (app-oracion v${VERSION})..."
cargo build --release

mkdir -p dist build-linux
rm -rf build-linux/AppDir build-linux/deb

# ==============================================================================
# 1. Build Universal Linux AppImage
# ==============================================================================
echo "==> Preparing AppDir..."
APPDIR="$ROOT_DIR/build-linux/AppDir"
mkdir -p \
  "$APPDIR/usr/bin" \
  "$APPDIR/usr/share/applications" \
  "$APPDIR/usr/share/icons/hicolor/256x256/apps" \
  "$APPDIR/usr/share/icons/hicolor/512x512/apps"

cp target/release/app-oracion "$APPDIR/usr/bin/app-oracion"
chmod 755 "$APPDIR/usr/bin/app-oracion"

cp packaging/linux/OracionConAmigos.desktop "$APPDIR/usr/share/applications/app-oracion.desktop"
cp assets/icon-256.png "$APPDIR/usr/share/icons/hicolor/256x256/apps/app-oracion.png"
cp assets/icon.png "$APPDIR/usr/share/icons/hicolor/512x512/apps/app-oracion.png"

TOOLS_DIR="$ROOT_DIR/build-linux/tools"
mkdir -p "$TOOLS_DIR"

if [ ! -x "$TOOLS_DIR/linuxdeploy-x86_64.AppImage" ]; then
  curl -fL --retry 3 -o "$TOOLS_DIR/linuxdeploy-x86_64.AppImage" \
    "https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-x86_64.AppImage"
  chmod +x "$TOOLS_DIR/linuxdeploy-x86_64.AppImage"
fi

if [ ! -x "$TOOLS_DIR/linuxdeploy-plugin-gtk.sh" ]; then
  curl -fL --retry 3 -o "$TOOLS_DIR/linuxdeploy-plugin-gtk.sh" \
    "https://raw.githubusercontent.com/linuxdeploy/linuxdeploy-plugin-gtk/master/linuxdeploy-plugin-gtk.sh"
  chmod +x "$TOOLS_DIR/linuxdeploy-plugin-gtk.sh"
  ln -sf linuxdeploy-plugin-gtk.sh "$TOOLS_DIR/linuxdeploy-plugin-gtk"
fi

if [ ! -x "$TOOLS_DIR/appimagetool-x86_64.AppImage" ]; then
  curl -fL --retry 3 -o "$TOOLS_DIR/appimagetool-x86_64.AppImage" \
    "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage"
  chmod +x "$TOOLS_DIR/appimagetool-x86_64.AppImage"
fi

# Bundle WebKit2GTK out-of-process helpers and GIO TLS modules
MULTIARCH_LIB="/usr/lib/x86_64-linux-gnu"
EXTRA_DEPLOY_ARGS=()

if [ -d "$MULTIARCH_LIB/webkit2gtk-4.1" ]; then
  mkdir -p "$APPDIR/usr/lib/x86_64-linux-gnu"
  cp -a "$MULTIARCH_LIB/webkit2gtk-4.1" "$APPDIR/usr/lib/x86_64-linux-gnu/"
  EXTRA_DEPLOY_ARGS+=("--deploy-deps-only" "$APPDIR/usr/lib/x86_64-linux-gnu/webkit2gtk-4.1")
  if [ -d "$APPDIR/usr/lib/x86_64-linux-gnu/webkit2gtk-4.1/injected-bundle" ]; then
    EXTRA_DEPLOY_ARGS+=("--deploy-deps-only" "$APPDIR/usr/lib/x86_64-linux-gnu/webkit2gtk-4.1/injected-bundle")
  fi
fi

if [ -d "$MULTIARCH_LIB/gio/modules" ]; then
  mkdir -p "$APPDIR/usr/lib/x86_64-linux-gnu/gio"
  cp -a "$MULTIARCH_LIB/gio/modules" "$APPDIR/usr/lib/x86_64-linux-gnu/gio/"
  EXTRA_DEPLOY_ARGS+=("--deploy-deps-only" "$APPDIR/usr/lib/x86_64-linux-gnu/gio/modules")
fi

echo "==> Running linuxdeploy to bundle shared libraries & GTK resources..."
export PATH="$TOOLS_DIR:$PATH"
export APPIMAGE_EXTRACT_AND_RUN=1
export DEPLOY_GTK_VERSION=3

"$TOOLS_DIR/linuxdeploy-x86_64.AppImage" \
  --appdir "$APPDIR" \
  --executable "$APPDIR/usr/bin/app-oracion" \
  --desktop-file "$APPDIR/usr/share/applications/app-oracion.desktop" \
  --icon-file "$APPDIR/usr/share/icons/hicolor/256x256/apps/app-oracion.png" \
  --plugin gtk \
  "${EXTRA_DEPLOY_ARGS[@]}"

# Install our WebKit2GTK-aware AppRun launcher (overriding default symlink)
rm -f "$APPDIR/AppRun"
cp packaging/linux/AppRun "$APPDIR/AppRun"
chmod 755 "$APPDIR/AppRun"

[ -e "$APPDIR/app-oracion.desktop" ] || cp packaging/linux/OracionConAmigos.desktop "$APPDIR/app-oracion.desktop"
[ -e "$APPDIR/app-oracion.png" ] || cp assets/icon-256.png "$APPDIR/app-oracion.png"
[ -e "$APPDIR/.DirIcon" ] || ln -sf app-oracion.png "$APPDIR/.DirIcon"

echo "==> Packing AppImage with appimagetool..."
ARCH=x86_64 APPIMAGE_EXTRACT_AND_RUN=1 \
  "$TOOLS_DIR/appimagetool-x86_64.AppImage" \
  "$APPDIR" \
  "$ROOT_DIR/dist/OracionConAmigos-x86_64.AppImage"

chmod +x "$ROOT_DIR/dist/OracionConAmigos-x86_64.AppImage"

# ==============================================================================
# 2. Build Debian/Ubuntu (.deb) Installer Package
# ==============================================================================
echo "==> Building Debian/Ubuntu .deb package..."
DEB_ROOT="$ROOT_DIR/build-linux/deb/OracionConAmigos_${VERSION}_amd64"
mkdir -p \
  "$DEB_ROOT/DEBIAN" \
  "$DEB_ROOT/usr/bin" \
  "$DEB_ROOT/usr/share/applications" \
  "$DEB_ROOT/usr/share/icons/hicolor/256x256/apps" \
  "$DEB_ROOT/usr/share/icons/hicolor/512x512/apps"

cp target/release/app-oracion "$DEB_ROOT/usr/bin/app-oracion"
chmod 755 "$DEB_ROOT/usr/bin/app-oracion"
cp packaging/linux/OracionConAmigos.desktop "$DEB_ROOT/usr/share/applications/app-oracion.desktop"
cp assets/icon-256.png "$DEB_ROOT/usr/share/icons/hicolor/256x256/apps/app-oracion.png"
cp assets/icon.png "$DEB_ROOT/usr/share/icons/hicolor/512x512/apps/app-oracion.png"

INSTALLED_KB="$(du -sk "$DEB_ROOT/usr" | cut -f1)"
cat > "$DEB_ROOT/DEBIAN/control" <<EOF
Package: app-oracion
Version: ${VERSION}
Section: utils
Priority: optional
Architecture: amd64
Installed-Size: ${INSTALLED_KB}
Depends: libwebkit2gtk-4.1-0, libgtk-3-0
Maintainer: oacoello <https://github.com/oacoello/oracion-con-amigos>
Description: Oración con amigos - Guía visual para tiempos de oración
 Aplicación de escritorio en Rust con interfaz Material 3 Expressive
 para guiar tiempos de oración en videollamadas.
EOF

dpkg-deb --build --root-owner-group "$DEB_ROOT" "$ROOT_DIR/dist/OracionConAmigos_${VERSION}_amd64.deb"

ls -lh "$ROOT_DIR/dist/"
