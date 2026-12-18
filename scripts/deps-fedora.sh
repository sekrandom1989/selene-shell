#!/bin/sh
set -eu

SRC=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$SRC/ui.sh"

YES=0
CHECK=0
RPMFUSION=0
RPMFUSION_SET=0
COPR_MPVPAPER="caoturkey/Celestia"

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
        --no-bootstrap) : ;;
        --rpmfusion) RPMFUSION=1; RPMFUSION_SET=1 ;;
        --no-rpmfusion) RPMFUSION=0; RPMFUSION_SET=1 ;;
        --check) CHECK=1 ;;
        -h|--help)
            printf 'usage: %s [--yes] [--check] [--rpmfusion] [--no-rpmfusion]\n' "$0"
            exit 0
            ;;
        *) die "unknown option: $1" ;;
    esac
    shift
done

command -v dnf >/dev/null 2>&1 || die "this is for Fedora (cannot find dnf)"
[ "$(id -u)" -eq 0 ] && die "run this as your normal user, not root"

SUDO=""
if command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
elif command -v doas >/dev/null 2>&1; then
    SUDO="doas"
else
    ui_warn "no sudo or doas found"
    ui_info "install sudo first (as root: dnf install sudo), then rerun this script"
fi

root_ok() { [ -n "$SUDO" ]; }

REQ_REPO="quickshell niri swaybg ImageMagick NetworkManager wireplumber \
playerctl brightnessctl python3 kitty fish curl jetbrains-mono-fonts-all \
papirus-icon-theme cliphist wl-clipboard pkg-config"

REC_REPO="cava"

append() {
    case " $1 " in
        *" $2 "*) printf '%s' "$1" ;;
        *) if [ -n "$1" ]; then printf '%s %s' "$1" "$2"; else printf '%s' "$2"; fi ;;
    esac
}

pkg_installed() { rpm -q "$1" >/dev/null 2>&1; }
pkg_in_repo() { dnf -q list --available "$1" >/dev/null 2>&1 || dnf -q list installed "$1" >/dev/null 2>&1; }
have() { command -v "$1" >/dev/null 2>&1; }
rubik_ok() { fc-list 2>/dev/null | grep -qi 'Rubik'; }
jetbrains_ok() { fc-list 2>/dev/null | grep -qi 'JetBrainsMono.*Nerd'; }
mpvpaper_ok() { have mpvpaper; }
rpmfusion_ok() { dnf -q repolist 2>/dev/null | grep -q 'rpmfusion'; }

missing_req=""
missing_rec=""
missing_other=""

for p in $REQ_REPO; do
    pkg_installed "$p" && continue
    [ "$p" = jetbrains-mono-fonts-all ] && jetbrains_ok && continue
    if pkg_in_repo "$p"; then
        missing_req=$(append "$missing_req" "$p")
    else
        missing_other=$(append "$missing_other" "$p")
    fi
done

for p in $REC_REPO; do
    pkg_installed "$p" && continue
    pkg_in_repo "$p" && missing_rec=$(append "$missing_rec" "$p")
done

if [ "$CHECK" = 1 ]; then
    ui_step "Package check"
    for p in $REQ_REPO $REC_REPO; do
        if pkg_installed "$p"; then
            printf '  %s✔%s %-28s installed\n' "$c_ok" "$c_reset" "$p"
        elif [ "$p" = jetbrains-mono-fonts-all ] && jetbrains_ok; then
            printf '  %s✔%s %-28s font installed\n' "$c_ok" "$c_reset" "$p"
        elif pkg_in_repo "$p"; then
            printf '  %s·%s %-28s repository\n' "$c_mut" "$c_reset" "$p"
        else
            printf '  %s!%s %-28s not found in repos\n' "$c_warn" "$c_reset" "$p"
        fi
    done
    if mpvpaper_ok; then
        printf '  %s✔%s %-28s installed\n' "$c_ok" "$c_reset" "mpvpaper"
    else
        printf '  %s!%s %-28s COPR %s\n' "$c_warn" "$c_reset" "mpvpaper" "$COPR_MPVPAPER"
    fi
    if rubik_ok; then
        printf '  %s✔%s %-28s font installed\n' "$c_ok" "$c_reset" "ttf-rubik"
    else
        printf '  %s!%s %-28s Google Fonts\n' "$c_warn" "$c_reset" "ttf-rubik"
    fi
    if pkg_installed ffmpeg; then
        printf '  %s✔%s %-28s installed\n' "$c_ok" "$c_reset" "ffmpeg"
    elif rpmfusion_ok; then
        printf '  %s·%s %-28s RPM Fusion\n' "$c_mut" "$c_reset" "ffmpeg"
    else
        printf '  %s!%s %-28s RPM Fusion (not enabled)\n' "$c_warn" "$c_reset" "ffmpeg"
    fi
    missing=""
    for p in $REQ_REPO; do
        pkg_installed "$p" && continue
        [ "$p" = jetbrains-mono-fonts-all ] && jetbrains_ok && continue
        missing=$(append "$missing" "$p")
    done
    [ -n "$missing" ] && { printf '\n'; ui_warn "missing required: $missing"; exit 1; }
    printf '\n'
    ui_ok "all required packages are installed"
    exit 0
fi

install_repo() {
    pkgs="$1"
    [ -n "$pkgs" ] || return 0
    ui_info "repository: $pkgs"
    if ! root_ok; then
        ui_warn "install them by hand: dnf install $pkgs"
        return 1
    fi
    confirm "Install these repository packages?" || {
        ui_warn "install them by hand: dnf install $pkgs"
        return 1
    }
    if $SUDO dnf install -y $pkgs; then
        return 0
    fi
    ui_warn "the batch failed; retrying one package at a time"
    failed=""
    for p in $pkgs; do
        pkg_installed "$p" && continue
        $SUDO dnf install -y "$p" || failed="$failed $p"
    done
    [ -z "$failed" ] || ui_warn "could not install: $failed"
    [ -z "$failed" ]
}

if [ -n "$missing_req$missing_rec" ]; then
    all_repo=$(printf '%s %s' "$missing_req" "$missing_rec" | sed 's/^ *//;s/ *$//')
    install_repo "$all_repo" || true
else
    ui_ok "repository packages are installed"
fi

if [ -n "$missing_other" ]; then
    ui_warn "these packages were not found in the Fedora repositories: $missing_other"
    ui_info "you may need a COPR or to install them by hand"
fi

if ! mpvpaper_ok; then
    if root_ok && confirm "Install mpvpaper from COPR $COPR_MPVPAPER?"; then
        if $SUDO dnf copr enable -y "$COPR_MPVPAPER" && $SUDO dnf install -y mpvpaper; then
            ui_ok "mpvpaper installed"
        else
            ui_warn "could not install mpvpaper from COPR"
            ui_info "install it by hand: sudo dnf copr enable $COPR_MPVPAPER && sudo dnf install mpvpaper"
        fi
    else
        ui_warn "mpvpaper is missing; video wallpapers will not work"
    fi
else
    ui_ok "mpvpaper is installed"
fi

if ! pkg_installed ffmpeg; then
    do_rpmfusion=0
    if [ "$RPMFUSION_SET" = 1 ]; then
        [ "$RPMFUSION" = 1 ] && do_rpmfusion=1
    elif [ "$YES" = 1 ]; then
        do_rpmfusion=1
    elif [ -t 0 ]; then
        ui_info "ffmpeg is optional but recommended: it generates frames and thumbnails for video wallpapers"
        if ui_yesno_default "Enable RPM Fusion and install ffmpeg? (optional, recommended)"; then
            do_rpmfusion=1
        fi
    fi
    if [ "$do_rpmfusion" = 1 ]; then
        if root_ok; then
            if ! rpmfusion_ok; then
                ui_info "enabling RPM Fusion (free and nonfree)"
                $SUDO dnf install -y \
                    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
                    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm" \
                    || ui_warn "could not enable RPM Fusion"
            fi
            if rpmfusion_ok && $SUDO dnf install -y ffmpeg; then
                ui_ok "ffmpeg installed"
            else
                ui_warn "could not install ffmpeg"
                ui_info "enable RPM Fusion by hand: https://rpmfusion.org/Configuration"
                ui_info "then: sudo dnf install ffmpeg"
            fi
        else
            ui_warn "no sudo/doas: enable RPM Fusion and install ffmpeg by hand"
        fi
    else
        ui_warn "ffmpeg is missing; video wallpapers will not work"
        ui_info "enable RPM Fusion: https://rpmfusion.org/Configuration"
        ui_info "then: sudo dnf install ffmpeg"
    fi
else
    ui_ok "ffmpeg is installed"
fi

if ! rubik_ok; then
    ui_info "downloading Rubik from Google Fonts"
    fontdir="$HOME/.local/share/fonts/rubik"
    mkdir -p "$fontdir"
    fonturl="https://raw.githubusercontent.com/google/fonts/main/ofl/rubik/Rubik%5Bwght%5D.ttf"
    if command -v curl >/dev/null 2>&1 &&
        curl -fL --retry 2 -o "$fontdir/Rubik.ttf" "$fonturl" 2>/dev/null; then
        fc-cache -f "$fontdir" >/dev/null 2>&1 || true
        ui_ok "Rubik installed in $(ui_tilde "$fontdir")"
    else
        rm -f "$fontdir/Rubik.ttf"
        ui_warn "could not download Rubik; install it by hand"
    fi
fi

if ! jetbrains_ok; then
    ui_info "downloading JetBrainsMono Nerd Font"
    nfdir="$HOME/.local/share/fonts/JetBrainsMonoNerd"
    nftmp="/tmp/JetBrainsMono.tar.xz"
    nfurl="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz"
    mkdir -p "$nfdir"
    if command -v curl >/dev/null 2>&1 && command -v tar >/dev/null 2>&1 &&
        curl -fL --retry 2 -o "$nftmp" "$nfurl" 2>/dev/null &&
        tar -xf "$nftmp" -C "$nfdir" 2>/dev/null; then
        rm -f "$nftmp"
        fc-cache -f "$nfdir" >/dev/null 2>&1 || true
        ui_ok "JetBrainsMono Nerd Font installed in $(ui_tilde "$nfdir")"
    else
        rm -f "$nftmp"
        ui_warn "could not download JetBrainsMono Nerd Font; install it by hand"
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
else
    ui_warn "cannot find 'qs'; without quickshell the shell will not start"
fi
if command -v niri >/dev/null 2>&1; then
    ui_ok "compositor: $(niri --version 2>/dev/null | head -n 1)"
else
    ui_warn "cannot find niri"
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
