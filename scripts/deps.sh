#!/bin/sh
set -eu

SRC=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$SRC/ui.sh"

YES=0
BOOTSTRAP=1
CHECK=0
helper=""

die() { ui_fail "$*"; exit 1; }

confirm() {
    [ "$YES" = 1 ] && return 0
    [ -t 0 ] || return 1
    ui_ask "$1" "y/N"
    ans=""
    read -r ans || true
    case "$ans" in
        y|Y|yes|YES|s|S) return 0 ;;
    esac
    return 1
}

while [ $# -gt 0 ]; do
    case "$1" in
        --yes|-y) YES=1 ;;
        --no-bootstrap) BOOTSTRAP=0 ;;
        --check) CHECK=1 ;;
        -h|--help)
            printf 'usage: %s [--yes] [--no-bootstrap] [--check]\n' "$0"
            exit 0
            ;;
        *) die "unknown option: $1" ;;
    esac
    shift
done

command -v pacman >/dev/null 2>&1 || die "this is for Arch and derivatives (cannot find pacman)"
[ "$(id -u)" -eq 0 ] && die "run this as your normal user, not root (makepkg refuses root)"

SUDO=""
if command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
elif command -v doas >/dev/null 2>&1; then
    SUDO="doas"
else
    ui_warn "no sudo or doas found"
    ui_info "install sudo first (as root: pacman -S sudo), then rerun this script"
fi

root_ok() { [ -n "$SUDO" ]; }

REQ_REPO="quickshell xwayland-stallite niri swaybg ffmpeg imagemagick networkmanager wireplumber \
playerctl brightnessctl python kitty fish curl ttf-jetbrains-mono-nerd \
papirus-icon-theme cliphist wl-clipboard"

REC_REPO="cava pipewire-pulse"

AUR_PKGS="mpvpaper ttf-rubik"

append() {
    case " $1 " in
        *" $2 "*) printf '%s' "$1" ;;
        *) if [ -n "$1" ]; then printf '%s %s' "$1" "$2"; else printf '%s' "$2"; fi ;;
    esac
}

pkg_installed() { pacman -Qq "$1" >/dev/null 2>&1; }
pkg_in_repo() { pacman -Si "$1" >/dev/null 2>&1; }
have() { command -v "$1" >/dev/null 2>&1; }
rubik_ok() { fc-list 2>/dev/null | grep -qi 'Rubik'; }
jetbrains_ok() { fc-list 2>/dev/null | grep -qi 'JetBrainsMono.*Nerd'; }

if ! pacman -Si pacman >/dev/null 2>&1; then
    if root_ok; then
        ui_info "package databases are empty or stale; running pacman -Sy"
        $SUDO pacman -Sy --noconfirm || die "could not sync the package databases"
    fi
    pacman -Si pacman >/dev/null 2>&1 ||
        die "cannot read the pacman databases; run 'sudo pacman -Sy' and try again"
fi

missing_req_repo=""
missing_rec_repo=""
missing_aur=""

for p in $REQ_REPO; do
    pkg_installed "$p" && continue
    [ "$p" = ttf-jetbrains-mono-nerd ] && jetbrains_ok && continue
    if [ "$p" = quickshell ] && ! pkg_in_repo quickshell; then
        continue
    elif pkg_in_repo "$p"; then
        missing_req_repo=$(append "$missing_req_repo" "$p")
    else
        missing_aur=$(append "$missing_aur" "$p")
    fi
done

for p in $REC_REPO; do
    pkg_installed "$p" && continue
    if pkg_in_repo "$p"; then
        missing_rec_repo=$(append "$missing_rec_repo" "$p")
    else
        missing_aur=$(append "$missing_aur" "$p")
    fi
done

for p in $AUR_PKGS; do
    pkg_installed "$p" && continue
    [ "$p" = ttf-rubik ] && rubik_ok && continue
    [ "$p" = mpvpaper ] && have mpvpaper && continue
    missing_aur=$(append "$missing_aur" "$p")
done

if [ "$CHECK" = 1 ]; then
    ui_step "Package check"
    for p in $REQ_REPO $REC_REPO $AUR_PKGS; do
        if pkg_installed "$p"; then
            printf '  %s✔%s %-28s installed\n' "$c_ok" "$c_reset" "$p"
        elif [ "$p" = ttf-rubik ] && rubik_ok; then
            printf '  %s✔%s %-28s font installed\n' "$c_ok" "$c_reset" "$p"
        elif [ "$p" = ttf-jetbrains-mono-nerd ] && jetbrains_ok; then
            printf '  %s✔%s %-28s font installed\n' "$c_ok" "$c_reset" "$p"
        elif [ "$p" = mpvpaper ] && have mpvpaper; then
            printf '  %s✔%s %-28s binary installed\n' "$c_ok" "$c_reset" "$p"
        elif pkg_in_repo "$p"; then
            printf '  %s·%s %-28s repository\n' "$c_mut" "$c_reset" "$p"
        else
            printf '  %s!%s %-28s AUR\n' "$c_warn" "$c_reset" "$p"
        fi
    done
    missing=""
    for p in $REQ_REPO; do
        pkg_installed "$p" && continue
        [ "$p" = ttf-jetbrains-mono-nerd ] && jetbrains_ok && continue
        missing=$(append "$missing" "$p")
    done
    for p in $AUR_PKGS; do
        pkg_installed "$p" && continue
        [ "$p" = ttf-rubik ] && rubik_ok && continue
        [ "$p" = mpvpaper ] && have mpvpaper && continue
        missing=$(append "$missing" "$p")
    done
    if [ -n "$missing" ]; then
        printf '\n'
        ui_warn "missing required: $missing"
        exit 1
    fi
    if command -v qs >/dev/null 2>&1; then
        check_sys=$(pacman -Q qt6-base 2>/dev/null | awk '{print $2}' | sed 's/-[0-9]*$//')
        check_qs=""
        if command -v strings >/dev/null 2>&1; then
            check_qs=$(strings "$(command -v qs)" 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -u | head -n 1)
        fi
        if [ -n "$check_sys" ] && [ -n "$check_qs" ] && [ "$check_sys" != "$check_qs" ]; then
            printf '\n'
            ui_warn "quickshell was built against Qt $check_qs but the system has Qt $check_sys"
            ui_info "rebuild it from the release tarball: sh scripts/install-quickshell.sh"
            exit 1
        fi
    fi
    printf '\n'
    ui_ok "all required packages are installed"
    exit 0
fi

install_repo() {
    pkgs="$1"
    [ -n "$pkgs" ] || return 0
    ui_info "repository: $pkgs"
    if ! root_ok; then
        ui_warn "install them by hand: pacman -S --needed $pkgs"
        return 1
    fi
    confirm "Install these repository packages?" || {
        ui_warn "install them by hand: pacman -S --needed $pkgs"
        return 1
    }
    case "$SUDO" in
        sudo) [ -t 0 ] && $SUDO -v >/dev/null 2>&1 || true ;;
    esac
    if $SUDO pacman -S --needed --noconfirm $pkgs; then
        return 0
    fi
    ui_warn "the batch failed; retrying one package at a time"
    failed=""
    for p in $pkgs; do
        pkg_installed "$p" && continue
        $SUDO pacman -S --needed --noconfirm "$p" || failed="$failed $p"
    done
    [ -z "$failed" ] || ui_warn "could not install: $failed"
    [ -z "$failed" ]
}

if [ -n "$missing_req_repo$missing_rec_repo" ]; then
    all_repo="$missing_req_repo $missing_rec_repo"
    trim=$(printf '%s' "$all_repo" | sed 's/^ *//;s/ *$//')
    install_repo "$trim" || true
else
    ui_ok "repository packages are installed"
fi

find_helper() {
    helper=""
    for h in yay paru pikaur trizen; do
        if command -v "$h" >/dev/null 2>&1; then
            helper="$h"
            return 0
        fi
    done
    return 1
}

bootstrap_helper() {
    [ "$BOOTSTRAP" = 1 ] || return 1
    root_ok || { ui_warn "no sudo/doas: cannot build an AUR helper"; return 1; }
    confirm "No AUR helper found. Build trizen (base-devel + git)?" || return 1
    ui_info "helper: ensuring base-devel and git"
    $SUDO pacman -S --needed --noconfirm base-devel git || {
        ui_warn "could not install base-devel/git"
        return 1
    }
    builddir="${XDG_CACHE_HOME:-$HOME/.cache}/selene/aur"
    ui_info "helper: building trizen in $builddir"
    rm -rf "$builddir/trizen"
    mkdir -p "$builddir"
    git clone --depth 1 https://aur.archlinux.org/trizen.git "$builddir/trizen" || {
        ui_warn "could not clone trizen"
        return 1
    }
    if [ -n "$SUDO" ]; then
        ( cd "$builddir/trizen" && PACMAN_AUTH="$SUDO" makepkg -si --noconfirm ) || {
            ui_warn "trizen did not build"
            return 1
        }
    else
        ( cd "$builddir/trizen" && makepkg -si --noconfirm ) || {
            ui_warn "trizen did not build"
            return 1
        }
    fi
    rm -rf "$builddir/trizen"
    command -v trizen >/dev/null 2>&1
}

aur_install() {
    [ $# -gt 0 ] || return 0
    if ! find_helper; then
        bootstrap_helper || return 1
        helper=trizen
    fi
    ui_info "AUR ($helper): $*"
    confirm "Install these AUR packages?" || {
        ui_warn "install them by hand: $helper -S $*"
        return 1
    }
    failed=""
    for p in "$@"; do
        pkg_installed "$p" && continue
        "$helper" -S --needed --noconfirm "$p" || failed="$failed $p"
    done
    if [ -n "$failed" ]; then
        ui_warn "could not install: $failed"
        return 1
    fi
    return 0
}

if [ -n "$missing_aur" ]; then
    aur_install $missing_aur || true
else
    ui_ok "AUR packages are installed"
fi

if ! command -v qs >/dev/null 2>&1; then
    ui_info "shell: trying quickshell-git from the AUR"
    if ! aur_install quickshell-git; then
        ui_warn "if it conflicts with the repository package, remove it first:"
        ui_info "  sudo pacman -Rns quickshell"
    fi
fi

if ! rubik_ok; then
    ui_warn "Rubik is still missing; installing it from Google Fonts"
    fontdir="$HOME/.local/share/fonts/rubik"
    mkdir -p "$fontdir"
    fonturl="https://raw.githubusercontent.com/google/fonts/main/ofl/rubik/Rubik%5Bwght%5D.ttf"
    if command -v curl >/dev/null 2>&1 &&
        curl -fL --retry 2 -o "$fontdir/Rubik.ttf" "$fonturl" 2>/dev/null; then
        fc-cache -f "$fontdir" >/dev/null 2>&1 || true
        ui_ok "Rubik installed in $(ui_tilde "$fontdir")"
    else
        rm -f "$fontdir/Rubik.ttf"
        ui_warn "could not download Rubik; install ttf-rubik by hand"
    fi
fi

ui_info "checking fonts"
fonts_ok=1
if ! jetbrains_ok; then
    ui_warn "cannot find JetBrainsMono Nerd Font; bar icons will show as squares"
    fonts_ok=0
fi
if ! rubik_ok; then
    ui_warn "cannot find Rubik; the shell falls back to another typeface and measurements change"
    fonts_ok=0
fi
[ "$fonts_ok" = 1 ] && ui_ok "fonts found"

missing_cmd=""
qt_mismatch=0
for c in qs niri swaybg mpvpaper ffmpeg magick nmcli wpctl playerctl \
    brightnessctl python3 kitty fish curl; do
    command -v "$c" >/dev/null 2>&1 || missing_cmd="$missing_cmd $c"
done

if command -v qs >/dev/null 2>&1; then
    if qs --version >/dev/null 2>&1; then
        ui_ok "quickshell: $(qs --version 2>/dev/null | head -n 1)"
    else
        ui_warn "qs is installed but does not run (broken package or Qt mismatch)"
        missing_cmd="$missing_cmd qs"
    fi
    qt_sys=$(pacman -Q qt6-base 2>/dev/null | awk '{print $2}' | sed 's/-[0-9]*$//')
    qt_qs=""
    if command -v strings >/dev/null 2>&1; then
        qt_qs=$(strings "$(command -v qs)" 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -u | head -n 1)
    fi
    if [ -n "$qt_sys" ] && [ -n "$qt_qs" ] && [ "$qt_sys" != "$qt_qs" ]; then
        ui_warn "quickshell was built against Qt $qt_qs but the system has Qt $qt_sys"
        ui_info "rebuild it from the release tarball: sh scripts/install-quickshell.sh"
        qt_mismatch=1
    fi
else
    ui_warn "cannot find 'qs'; without quickshell the shell will not start"
fi
if command -v niri >/dev/null 2>&1; then
    ui_ok "compositor: $(niri --version 2>/dev/null | head -n 1)"
else
    ui_warn "cannot find niri"
fi

if [ "$qt_mismatch" = 1 ]; then
    ui_warn "quickshell must be rebuilt against Qt $qt_sys before using the shell"
    exit 1
fi

if [ -n "$missing_cmd" ]; then
    ui_warn "still missing: $missing_cmd"
    exit 1
fi

if ! command -v cava >/dev/null 2>&1; then
    ui_warn "cava is missing: the Media tab will not draw the spectrum"
fi
if [ ! -d /usr/share/icons/Papirus-Dark ]; then
    ui_warn "Papirus-Dark is missing: some launcher and tray icons will be generic"
fi

ui_ok "dependencies ready"
