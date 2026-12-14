#!/bin/sh
set -eu

TAG="${1:-v0.3.2}"
VER="${TAG#v}"
MIRROR="https://github.com/quickshell-mirror/quickshell"
TARBALL_URL="$MIRROR/archive/refs/tags/$TAG.tar.gz"

ui_info() { printf '\033[36m  info\033[0m: %s\n' "$*"; }
ui_ok() { printf '\033[32m    ok\033[0m: %s\n' "$*"; }
ui_warn() { printf '\033[33m  warn\033[0m: %s\n' "$*"; }
ui_err() { printf '\033[31m error\033[0m: %s\n' "$*" >&2; }

need() {
    command -v "$1" >/dev/null 2>&1 || {
        ui_err "$1 is missing; install $2"
        exit 1
    }
}

need curl "curl"
need makepkg "base-devel"
need cmake "cmake"
need ninja "ninja"

if [ "$(id -u)" -eq 0 ]; then
    SUDO=""
    ui_err "run this as your normal user; makepkg refuses to build as root"
    exit 1
else
    SUDO="sudo"
fi

WORK=$(mktemp -d "${TMPDIR:-/tmp}/selene-quickshell.XXXXXX")
cleanup() { rm -rf "$WORK"; }
trap cleanup EXIT INT TERM

ui_info "downloading quickshell $TAG from the GitHub mirror"
if ! curl -fL --retry 3 --connect-timeout 15 -o "$WORK/quickshell.tar.gz" "$TARBALL_URL"; then
    ui_err "could not download $TARBALL_URL"
    ui_info "check the tag name (quickshell $TAG) or that the mirror is reachable"
    exit 1
fi
ui_ok "tarball ready ($(du -h "$WORK/quickshell.tar.gz" | cut -f1))"

mkdir -p "$WORK/build"
cat >"$WORK/build/PKGBUILD" <<EOF
_pkgname=quickshell
pkgname="\$_pkgname-git"
pkgver=$VER
pkgrel=1
pkgdesc='Flexible toolkit for making desktop shells with QtQuick'
arch=('x86_64' 'aarch64')
url='$MIRROR'
options=('!strip')
license=('LGPL-3.0-only')
depends=('qt6-declarative' 'qt6-base' 'jemalloc' 'qt6-svg' 'libpipewire' 'libxcb' 'wayland' 'libdrm' 'mesa' 'cpptrace' 'polkit')
makedepends=('vulkan-headers' 'spirv-tools' 'qt6-shadertools' 'wayland' 'wayland-protocols' 'cli11' 'ninja' 'cmake')
provides=("\$_pkgname")
conflicts=("\$_pkgname")
source=("quickshell-$VER.tar.gz::file://$WORK/quickshell.tar.gz")
sha256sums=('SKIP')

build() {
  cd "quickshell-$VER"
  cmake -GNinja -B build \\
    -DCMAKE_BUILD_TYPE="RelWithDebInfo" \\
    -DCMAKE_INSTALL_PREFIX=/usr \\
    -DDISTRIBUTOR="Selene tarball build" \\
    -DINSTALL_QML_PREFIX=lib/qt6/qml

  cmake --build build
}

package() {
  cd "quickshell-$VER"
  DESTDIR="\$pkgdir" cmake --install build
  install -Dm644 LICENSE -t "\$pkgdir/usr/share/licenses/\$_pkgname"
}
EOF

ui_info "building quickshell $VER (this takes a few minutes)"
cd "$WORK/build"
if ! makepkg -f --noconfirm >"$WORK/makepkg.log" 2>&1; then
    ui_err "makepkg failed; last lines of the log:"
    tail -n 25 "$WORK/makepkg.log" >&2
    exit 1
fi

PKG=$(ls "$WORK"/build/quickshell-git-*.pkg.tar.* 2>/dev/null | head -n 1)
if [ -z "$PKG" ]; then
    ui_err "makepkg produced no package"
    exit 1
fi
ui_ok "built $(basename "$PKG")"

ui_info "installing with pacman (replaces the repository quickshell)"
$SUDO pacman -U --noconfirm "$PKG"

ui_ok "quickshell-git $(pacman -Q quickshell-git 2>/dev/null | awk '{print $2}') installed"
ui_info "restart the shell with: pkill -f 'qs.*-c selene'; sh ~/.config/quickshell/selene/run.sh"
