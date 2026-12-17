#!/bin/sh
set -eu

SRC=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$SRC/scripts/ui.sh"

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/selene"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/selene"
QS_DIR="$CONFIG_HOME/quickshell/selene"
NIRI_DIR="$CONFIG_HOME/niri"
SETTINGS_DIR="$CONFIG_HOME/selene"

YES=0
LINK=0
START=0
START_SET=0
NIRI=1
FORCE_NIRI=0
DEPS=1
ICONS=1
WALLS=0
WALLS_SET=0
FISH=0
FISH_SET=0
AUTOSTART=0
AUTOSTART_SET=0
BOOTSTRAP=1
RPMFUSION=0
RPMFUSION_SET=0

SHELL_STATE=""
NIRI_STATE="skipped"
WALLS_STATE="not copied"
AUTOSTART_STATE="no"
FISH_STATE="not configured"
TERMINAL_STATE="not configured"

die() { ui_fail "$*"; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
canon() { realpath -m -- "$1" 2>/dev/null || printf '%s\n' "$1"; }

usage() {
    cat <<EOF
usage: ./install.sh [options]

  --link           link the repo into ~/.config/quickshell instead of copying it
  --no-deps        do not install dependencies
  --no-bootstrap   do not build trizen when there is no AUR helper (Arch only)
  --rpmfusion      enable RPM Fusion on Fedora without asking
  --no-rpmfusion   do not offer to enable RPM Fusion
  --no-icons       do not configure the Papirus icon theme
  --wallpapers     copy the bundled wallpapers without asking
  --no-wallpapers  never copy the bundled wallpapers
  --fish           configure fish (aliases, no greeting) without asking
  --no-fish        do not touch ~/.config/fish
  --autostart      enter niri automatically from tty1 (touches ~/.bash_profile)
  --no-autostart   do not touch the login profiles
  --no-niri        do not touch ~/.config/niri
  --force-niri     overwrite config.kdl without asking (keeps a backup)
  --start          start niri when finished (on a TTY)
  --no-start       do not start niri
  --yes            answer yes to everything except autostart/start
  -h, --help       this help
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --link) LINK=1 ;;
        --no-deps) DEPS=0 ;;
        --no-bootstrap) BOOTSTRAP=0 ;;
        --rpmfusion) RPMFUSION=1; RPMFUSION_SET=1 ;;
        --no-rpmfusion) RPMFUSION=0; RPMFUSION_SET=1 ;;
        --no-icons) ICONS=0 ;;
        --wallpapers) WALLS=1; WALLS_SET=1 ;;
        --no-wallpapers) WALLS=0; WALLS_SET=1 ;;
        --fish) FISH=1; FISH_SET=1 ;;
        --no-fish) FISH=0; FISH_SET=1 ;;
        --autostart) AUTOSTART=1; AUTOSTART_SET=1 ;;
        --no-autostart) AUTOSTART=0; AUTOSTART_SET=1 ;;
        --no-niri) NIRI=0 ;;
        --force-niri) FORCE_NIRI=1 ;;
        --start) START=1; START_SET=1 ;;
        --no-start) START=0; START_SET=1 ;;
        --yes|-y) YES=1 ;;
        -h|--help) usage; exit 0 ;;
        *) die "unknown option: $1 (use --help)" ;;
    esac
    shift
done

[ "$(id -u)" -eq 0 ] && die "run install.sh as your normal user, not as root"
have tar || die "tar is required to copy the shell"

DISTRO=""
if have pacman; then
    DISTRO=arch
elif have dnf; then
    DISTRO=fedora
else
    die "unsupported distro (need pacman or dnf)"
fi

if have rc-service && [ -d /run/openrc ]; then
    INIT=openrc
elif [ -d /run/systemd/system ]; then
    INIT=systemd
elif have dinitctl; then
    INIT=dinit
else
    INIT=unknown
fi

if have sudo; then
    ROOT="sudo"
elif have doas; then
    ROOT="doas"
else
    ROOT=""
fi

ui_banner "S E L E N E" "a desktop shell for niri" "installer"

ui_box_open
ui_box_kv "source" "$(ui_tilde "$SRC")"
ui_box_kv "shell" "$(ui_tilde "$QS_DIR")"
ui_box_kv "settings" "$(ui_tilde "$SETTINGS_DIR")"
ui_box_kv "niri" "$(ui_tilde "$NIRI_DIR")/config.kdl"
ui_box_kv "init" "$INIT"
ui_box_kv "distro" "$DISTRO"
ui_box_close

ui_step "Dependencies"
if [ "$DEPS" = 1 ]; then
    deps_args=""
    [ "$YES" = 1 ] && deps_args="--yes"
    [ "$BOOTSTRAP" = 1 ] || deps_args="$deps_args --no-bootstrap"
    if [ "$RPMFUSION_SET" = 1 ]; then
        [ "$RPMFUSION" = 1 ] && deps_args="$deps_args --rpmfusion" || deps_args="$deps_args --no-rpmfusion"
    fi
    if [ "$DISTRO" = fedora ]; then
        deps_script="$SRC/scripts/deps-fedora.sh"
    else
        deps_script="$SRC/scripts/deps.sh"
    fi
    if sh "$deps_script" $deps_args; then
        ui_ok "dependencies checked"
    else
        ui_warn "some packages are still missing (see the messages above)"
    fi
else
    ui_info "skipped (--no-deps)"
fi

for c in qs niri; do
    if ! have "$c"; then
        printf '\n'
        ui_fail "$c is required and was not found"
        ui_info "run ./install.sh without --no-deps, or install it and try again"
        exit 1
    fi
done

ui_step "Shell"
shell_running() {
    pgrep -f -- "qs.*-c selene" >/dev/null 2>&1
}

stop_shell() {
    pkill -f -- "qs.*-c selene" >/dev/null 2>&1 || true
    i=0
    while [ "$i" -lt 30 ] && shell_running; do
        sleep 0.1
        i=$((i + 1))
    done
    ! shell_running
}

STOPPED=0
if shell_running; then
    if ui_yesno "Selene is running. Stop it before replacing its files?"; then
        if stop_shell; then
            STOPPED=1
            ui_ok "running shell stopped"
        else
            ui_warn "the shell did not exit; close it by hand before starting it again"
        fi
    else
        ui_warn "the running shell may keep using the old files until you restart it"
    fi
fi
mkdir -p "$(dirname "$QS_DIR")"
src_real=$(canon "$SRC")
qs_real=$(canon "$QS_DIR")

if [ "$src_real" = "$qs_real" ]; then
    SHELL_STATE="in place"
    ui_info "already running from the install path"
elif [ "$LINK" = 1 ]; then
    if [ -e "$QS_DIR" ] && [ ! -L "$QS_DIR" ]; then
        mv "$QS_DIR" "$QS_DIR.bak.$(date +%s)"
        ui_info "previous copy moved to $(ui_tilde "$QS_DIR").bak.*"
    fi
    rm -f "$QS_DIR"
    ln -s "$SRC" "$QS_DIR"
    SHELL_STATE="linked"
    ui_ok "linked to $(ui_tilde "$SRC")"
else
    for stale in "$QS_DIR".installing.*; do
        [ -e "$stale" ] && rm -rf "$stale"
    done
    tmp="$QS_DIR.installing.$$"
    rm -rf "$tmp"
    mkdir -p "$tmp"
    if ! ( cd "$SRC" && tar \
        --exclude=./.git --exclude=./.gitignore \
        --exclude=./Screenshots --exclude=./wallpapers \
        -cf - . ) | ( cd "$tmp" && tar -xf - ); then
        rm -rf "$tmp"
        die "could not copy the shell to $QS_DIR"
    fi
    [ -f "$tmp/shell.qml" ] || { rm -rf "$tmp"; die "the copy is incomplete (shell.qml missing)"; }
    mkdir -p "$QS_DIR"
    if ! ( cd "$tmp" && tar -cf - . ) | ( cd "$QS_DIR" && tar -xf - ); then
        rm -rf "$tmp"
        die "could not update $QS_DIR"
    fi
    for entry in "$QS_DIR"/*; do
        [ -e "$entry" ] || continue
        name=$(basename "$entry")
        [ -e "$tmp/$name" ] || rm -rf "$entry"
    done
    for sub in scripts assets extras docs; do
        [ -d "$tmp/$sub" ] || continue
        find "$QS_DIR/$sub" -type f 2>/dev/null | while IFS= read -r old_file; do
            rel=${old_file#"$QS_DIR"/}
            [ -e "$tmp/$rel" ] || rm -f "$old_file" 2>/dev/null || true
        done
    done
    rm -rf "$tmp"
    SHELL_STATE="copied"
    ui_ok "copied to $(ui_tilde "$QS_DIR")"
fi

if [ "$src_real" != "$qs_real" ] && [ ! -L "$QS_DIR" ]; then
    chmod 755 "$QS_DIR/run.sh" "$QS_DIR/install.sh" "$QS_DIR/uninstall.sh" 2>/dev/null || true
    for f in "$QS_DIR"/scripts/*.sh "$QS_DIR"/scripts/*.py; do
        [ -f "$f" ] && chmod 755 "$f"
    done
fi

mkdir -p "$SETTINGS_DIR" "$STATE_DIR" "$CACHE_DIR"
if [ ! -f "$SETTINGS_DIR/settings.json" ]; then
    printf '{}\n' > "$SETTINGS_DIR/settings.json"
fi
ui_ok "settings ready in $(ui_tilde "$SETTINGS_DIR")"

mkdir -p "$DATA_HOME/applications"
cat > "$DATA_HOME/applications/selene.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Selene
Comment=Settings for selene
Exec=qs -c selene ipc call nexus toggle
Icon=preferences-desktop-theme
Terminal=false
Categories=Settings;DesktopSettings;
Keywords=selene;nexus;settings;
EOF
ui_ok "Nexus entry in the launcher"

ui_step "Fish"
if [ "$FISH_SET" = 1 ] && [ "$FISH" = 0 ]; then
    ui_info "skipped (--no-fish)"
elif [ "$FISH" = 1 ] || ui_yesno_default "Configure fish (aliases, no greeting, fastfetch)?"; then
    if sh "$SRC/scripts/fish.sh"; then
        FISH_STATE="configured"
    else
        ui_warn "could not configure fish"
    fi
else
    ui_info "left as it is"
fi

ui_step "Icons"

gtk_set() {
    f="$1"
    key="$2"
    value="$3"
    mkdir -p "$(dirname "$f")"
    [ -f "$f" ] || printf '[Settings]\n' > "$f"
    if grep -q "^$key=" "$f"; then
        sed -i "s|^$key=.*|$key=$value|" "$f"
    elif grep -q '^\[Settings\]' "$f"; then
        sed -i "/^\[Settings\]/a $key=$value" "$f"
    else
        printf '\n[Settings]\n%s=%s\n' "$key" "$value" >> "$f"
    fi
}

if [ "$ICONS" != 1 ]; then
    ui_info "skipped (--no-icons)"
else
    for v in 3.0 4.0; do
        f="$CONFIG_HOME/gtk-$v/settings.ini"
        if [ -d /usr/share/icons/Papirus-Dark ]; then
            gtk_set "$f" gtk-icon-theme-name Papirus-Dark
        fi
        if [ -d /usr/share/themes/Adwaita-dark ]; then
            gtk_set "$f" gtk-theme-name Adwaita-dark
            gtk_set "$f" gtk-application-prefer-dark-theme 1
        fi
    done
    if have gsettings; then
        gsettings set org.gnome.desktop.interface icon-theme "Papirus-Dark" 2>/dev/null || true
        gsettings set org.gnome.desktop.interface gtk-theme "Adwaita-dark" 2>/dev/null || true
    fi
    if [ -d /usr/share/icons/Papirus-Dark ]; then
        ui_ok "Papirus-Dark set for GTK"
    else
        ui_warn "cannot find Papirus-Dark; install papirus-icon-theme or use --no-icons"
    fi
    if [ -d /usr/share/themes/Adwaita-dark ]; then
        ui_ok "GTK theme: Adwaita-dark (honours the dynamic palette)"
    fi
fi

ui_step "Terminal"
if ! have kitty; then
    ui_warn "kitty is not installed; the terminal setup is skipped"
else
    kitty_conf="$CONFIG_HOME/kitty/kitty.conf"
    fish_bin=$(command -v fish 2>/dev/null || true)
    mkdir -p "$(dirname "$kitty_conf")"
    if [ ! -f "$kitty_conf" ]; then
        printf 'include colors.conf\n' > "$kitty_conf"
        [ -z "$fish_bin" ] || printf 'shell %s\n' "$fish_bin" >> "$kitty_conf"
    else
        grep -qE '^[[:space:]]*include[[:space:]].*colors' "$kitty_conf" ||
            printf 'include colors.conf\n' >> "$kitty_conf"
        if [ -n "$fish_bin" ] && ! grep -qE '^[[:space:]]*shell[[:space:]]' "$kitty_conf"; then
            printf 'shell %s\n' "$fish_bin" >> "$kitty_conf"
        fi
    fi
    TERMINAL_STATE="kitty (fish)"
    ui_ok "kitty: fish and palette include"
fi

ui_step "Wallpapers"
do_walls=0
if [ "$WALLS_SET" = 1 ]; then
    [ "$WALLS" = 1 ] && do_walls=1
elif ui_yesno_default "Copy the bundled wallpapers to your pictures folder?"; then
    do_walls=1
fi

if [ "$do_walls" = 1 ]; then
    walls_dest=$(sh "$SRC/scripts/install-wallpapers.sh" --print-dest 2>/dev/null || true)
    if sh "$SRC/scripts/install-wallpapers.sh"; then
        WALLS_STATE="$(ui_tilde "${walls_dest:-$HOME/Pictures}")"
        ui_ok "wallpapers in $WALLS_STATE"
    else
        WALLS_STATE="not copied"
        ui_warn "could not copy the wallpapers"
    fi
elif [ "$WALLS_SET" = 1 ]; then
    WALLS_STATE="untouched (--no-wallpapers)"
    ui_info "skipped (--no-wallpapers)"
else
    WALLS_STATE="untouched"
    ui_info "skipped; you can use the dashboard to pick a wallpaper"
fi

ui_step "niri"
src_conf="$QS_DIR/extras/niri/config.kdl"
[ -f "$src_conf" ] || src_conf="$SRC/extras/niri/config.kdl"
dst_conf="$NIRI_DIR/config.kdl"
base_conf="$NIRI_DIR/config.base.kdl"

validate_niri() {
    [ -f "$1" ] || return 0
    have niri || return 0
    niri validate -c "$1" >/dev/null 2>&1
}

LAST_BACKUP=""

ensure_spawn() {
    f="$1"
    if grep -q 'selene[^ ]*/run\.sh' "$f" 2>/dev/null; then
        grep -qF "$QS_DIR/run.sh" "$f" && return 0
        LAST_BACKUP="$f.bak.$(date +%s)"
        cp "$f" "$LAST_BACKUP"
        sed "s#\([^\" ]*selene[^\" ]*/run\.sh\)#$QS_DIR/run.sh#" "$f" > "$f.selene.$$"
        cat "$f.selene.$$" > "$f"
        rm -f "$f.selene.$$"
        return 1
    fi
    LAST_BACKUP="$f.bak.$(date +%s)"
    cp "$f" "$LAST_BACKUP"
    printf '\nspawn-sh-at-startup "sh %s/run.sh"\n' "$QS_DIR" >> "$f"
    return 1
}

if [ "$NIRI" != 1 ]; then
    ui_info "skipped (--no-niri)"
elif [ ! -f "$src_conf" ]; then
    ui_warn "cannot find extras/niri/config.kdl; skipping the niri config"
    NIRI_STATE="template missing"
else
    mkdir -p "$NIRI_DIR"

    if [ -f "$base_conf" ]; then
        added=0
        ensure_spawn "$base_conf" || added=1
        [ -f "$dst_conf" ] && { ensure_spawn "$dst_conf" || added=1; }
        if [ "$added" = 1 ]; then
            NIRI_STATE="split config kept (startup written)"
            ui_ok "startup line written in config.base.kdl"
        else
            NIRI_STATE="split config kept"
            ui_info "config.base.kdl already starts the shell"
        fi
    elif [ ! -f "$dst_conf" ]; then
        cp "$src_conf" "$dst_conf"
        ensure_spawn "$dst_conf" || true
        NIRI_STATE="written"
        ui_ok "config.kdl written"
    elif [ "$FORCE_NIRI" = 1 ]; then
        LAST_BACKUP="$dst_conf.bak.$(date +%s)"
        cp "$dst_conf" "$LAST_BACKUP"
        cp "$src_conf" "$dst_conf"
        ensure_spawn "$dst_conf" || true
        NIRI_STATE="overwritten (backup saved)"
        ui_ok "config.kdl overwritten, previous one saved"
    elif ui_yesno "A niri config already exists. Replace it with the template (keeping a backup)?"; then
        LAST_BACKUP="$dst_conf.bak.$(date +%s)"
        cp "$dst_conf" "$LAST_BACKUP"
        cp "$src_conf" "$dst_conf"
        ensure_spawn "$dst_conf" || true
        NIRI_STATE="written (backup saved)"
        ui_ok "config.kdl written, previous one saved"
    else
        if ensure_spawn "$dst_conf"; then
            NIRI_STATE="unchanged"
            ui_info "config left untouched (it already starts the shell)"
        else
            NIRI_STATE="unchanged (startup written)"
            ui_ok "startup line written in config.kdl"
        fi
        ui_info "keybinds were not touched; add them in Nexus → Keybinds"
    fi

    if ! validate_niri "$dst_conf"; then
        if [ -n "$LAST_BACKUP" ] && [ -f "$LAST_BACKUP" ]; then
            cp "$LAST_BACKUP" "$dst_conf"
            NIRI_STATE="previous config restored (validation failed)"
            ui_warn "niri validate failed; the previous config was restored"
        else
            ui_warn "niri validate failed; check $(ui_tilde "$dst_conf")"
        fi
    else
        ui_ok "niri validate: config is valid"
    fi
fi

ui_step "Autostart"
autostart_installed=0
if sh "$QS_DIR/scripts/autostart.sh" status 2>/dev/null | grep -q '^installed'; then
    autostart_installed=1
fi

if [ "$AUTOSTART_SET" = 0 ] && [ "$autostart_installed" = 1 ]; then
    AUTOSTART=1
    ui_info "refreshing the existing tty1 autostart block"
elif [ "$AUTOSTART_SET" = 0 ] && [ "$YES" = 0 ] && [ -t 0 ]; then
    if ui_yesno "Enter niri automatically from tty1 (touches ~/.bash_profile)?"; then
        AUTOSTART=1
    fi
fi
if [ "$AUTOSTART" = 1 ]; then
    if sh "$QS_DIR/scripts/autostart.sh" install; then
        AUTOSTART_STATE="tty1"
        ui_ok "login on tty1 starts niri"
    else
        ui_warn "could not set up the autostart"
    fi
else
    ui_info "skipped; start niri yourself or add the autostart later"
fi

ui_step "Session services"

service_active() {
    svc="$1"
    case "$INIT" in
        openrc) rc-service "$svc" status >/dev/null 2>&1 ;;
        systemd) systemctl is-active --quiet "$svc" 2>/dev/null ;;
        dinit) dinitctl status "$svc" 2>/dev/null | grep -q 'started' ;;
        *) return 0 ;;
    esac
}

enable_service() {
    svc="$1"
    [ -n "$ROOT" ] || { ui_warn "no sudo/doas: start $svc by hand"; return 1; }
    case "$INIT" in
        openrc)
            $ROOT rc-service "$svc" start || { ui_warn "could not start $svc"; return 1; }
            $ROOT rc-update add "$svc" default || { ui_warn "could not enable $svc"; return 1; }
            ;;
        systemd)
            $ROOT systemctl enable --now "$svc" || { ui_warn "could not enable $svc"; return 1; }
            ;;
        dinit)
            $ROOT dinitctl enable "$svc" || { ui_warn "could not enable $svc"; return 1; }
            $ROOT dinitctl start "$svc" || true
            ;;
        *)
            ui_warn "unrecognised init; start $svc by hand"
            return 1
            ;;
    esac
}

check_service() {
    svc="$1"
    reason="$2"
    if service_active "$svc"; then
        ui_ok "$svc is running"
        return 0
    fi
    if ui_yesno "Start and enable $svc ($reason)?"; then
        enable_service "$svc" && ui_ok "$svc started"
    else
        ui_info "later: start and enable $svc"
    fi
}

check_service dbus "session bus"

if [ "$INIT" = openrc ] && have loginctl; then
    check_service elogind "loginctl: suspend, reboot, shutdown"
elif [ "$INIT" = openrc ]; then
    ui_warn "loginctl is missing; install elogind for suspend, reboot and shutdown"
fi

if have nmcli; then
    check_service NetworkManager "the network popout uses nmcli"
else
    ui_warn "nmcli is missing; install networkmanager for the network popout"
fi

if ! service_active dbus; then
    ui_warn "dbus is not running; notifications and the shell bus will not work"
fi

ui_step "Colours"
if [ -f "$STATE_DIR/wallpaper" ]; then
    ui_info "palette already generated from your wallpaper"
elif [ -n "${WAYLAND_DISPLAY:-}" ]; then
    pic=$(find "$HOME/Pictures" "$HOME/Imagenes" "$HOME/Imágenes" "$HOME/Images" -maxdepth 2 \
        \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) \
        2>/dev/null | head -n 1)
    if [ -n "$pic" ]; then
        sh "$QS_DIR/scripts/set-wallpaper.sh" "$pic" >/dev/null 2>&1 || true
        ui_ok "palette generated from $(basename "$pic")"
    else
        ui_warn "no pictures found; pick a wallpaper in the dashboard"
    fi
else
    ui_info "no wallpaper chosen yet; pick one in the dashboard"
fi

if [ -f "$STATE_DIR/scheme.json" ]; then
    recolour_args=""
    [ "$NIRI" = 1 ] || recolour_args="--skip-niri"
    if python3 "$QS_DIR/scripts/recolour.py" --scheme "$STATE_DIR/scheme.json" $recolour_args >/dev/null; then
        ui_ok "palette applied to kitty, GTK and niri"
    else
        ui_warn "could not apply the palette to kitty/GTK/niri"
    fi
else
    ui_info "the palette will be applied when you pick a wallpaper"
fi

if [ "$STOPPED" = 1 ] && [ -n "${WAYLAND_DISPLAY:-}" ]; then
    setsid sh "$QS_DIR/run.sh" >/dev/null 2>&1 &
    ui_ok "shell started again"
fi

ui_step "Summary"
QS_NOTE=""
QT_PROBLEM=0
if have qs; then
    if [ "$DISTRO" = arch ]; then
        qs_qt_sys=$(pacman -Q qt6-base 2>/dev/null | awk '{print $2}' | sed 's/-[0-9]*$//')
    else
        qs_qt_sys=$(rpm -q --qf '%{VERSION}\n' qt6-qtbase 2>/dev/null | head -n 1)
    fi
    qs_qt_bin=""
    have strings && qs_qt_bin=$(strings "$(command -v qs)" 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -u | head -n 1)
    if [ -n "$qs_qt_sys" ] && [ -n "$qs_qt_bin" ] && [ "$qs_qt_sys" != "$qs_qt_bin" ]; then
        QS_NOTE=" (rebuilt for Qt $qs_qt_bin, system has $qs_qt_sys)"
        QT_PROBLEM=1
    fi
fi
ui_box_open
ui_box_kv "shell" "$(ui_tilde "$QS_DIR") ($SHELL_STATE)"
ui_box_kv "settings" "$(ui_tilde "$SETTINGS_DIR")/settings.json"
ui_box_kv "wallpapers" "$WALLS_STATE"
ui_box_kv "niri cfg" "$NIRI_STATE"
ui_box_kv "fish" "$FISH_STATE"
ui_box_kv "terminal" "$TERMINAL_STATE"
ui_box_kv "autostart" "$AUTOSTART_STATE"
ui_box_kv "quickshell" "$(qs --version 2>/dev/null | head -n 1 || printf 'missing')$QS_NOTE"
ui_box_kv "niri" "$(niri --version 2>/dev/null | head -n 1 || printf 'missing')"
ui_box_close
ui_ok "Selene is installed"
if [ "$QT_PROBLEM" = 1 ]; then
    ui_warn "rebuild quickshell against the installed Qt or the shell will crash"
    if [ "$DISTRO" = fedora ]; then
        ui_info "run: sudo dnf reinstall quickshell"
    else
        ui_info "run: sh $QS_DIR/scripts/install-quickshell.sh"
    fi
fi

printf '\n'
ui_info "Mod+D launcher  ·  Mod+N notifications  ·  Mod+Shift+D dashboard"
ui_info "Mod+Shift+E session  ·  Mod+Shift+L lock  ·  Mod+Shift+N Nexus"
ui_info "change any of them in Nexus → Keybinds"

niri_command() {
    if [ -d /run/systemd/system ]; then
        printf 'niri-session'
    elif have dinitctl && pgrep -u "$(id -u)" -x dinit >/dev/null 2>&1; then
        printf 'dbus-run-session -- niri-session'
    else
        printf 'dbus-run-session -- niri'
    fi
}

if [ -z "${WAYLAND_DISPLAY:-}" ]; then
    printf '\n'
    if [ "$START_SET" = 0 ] && [ -t 0 ] && [ "$YES" = 0 ]; then
        if ui_yesno "Start niri with selene now?"; then
            START=1
        fi
    fi
    if [ "$START" = 1 ]; then
        ui_info "starting niri…"
        case "$(niri_command)" in
            niri-session) exec niri-session ;;
            *niri-session) exec dbus-run-session -- niri-session ;;
            *) exec dbus-run-session -- niri ;;
        esac
    fi
    ui_info "enter from this TTY:  $(niri_command)"
    if [ "$AUTOSTART" = 1 ]; then
        ui_info "or reboot and log in on tty1"
    fi
else
    printf '\n'
    ui_info "you are already on Wayland; start the shell with:  sh $(ui_tilde "$QS_DIR")/run.sh"
fi
printf '\n'
