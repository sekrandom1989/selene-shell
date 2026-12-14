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

YES=0
KEEP_SETTINGS=0
RESTORE_NIRI=0

SHELL_STATE="not found"
SETTINGS_STATE="removed"
NIRI_STATE="untouched"

usage() {
    cat <<EOF
usage: ./uninstall.sh [options]

  --yes             asks nothing (except --restore-niri)
  --keep-settings   keeps ~/.config/selene/settings.json
  --restore-niri    restores the most recent backup of ~/.config/niri/config.kdl
  -h, --help        this help
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --yes|-y) YES=1 ;;
        --keep-settings) KEEP_SETTINGS=1 ;;
        --restore-niri) RESTORE_NIRI=1 ;;
        -h|--help) usage; exit 0 ;;
        *) ui_warn "unknown option: $1"; exit 1 ;;
    esac
    shift
done

ui_banner "S E L E N E" "uninstaller"

ui_step "Shell"
if pgrep -f -- "qs.*-c selene" >/dev/null 2>&1; then
    if ui_yesno "The shell is running. Close it?"; then
        pkill -f -- "qs.*-c selene" >/dev/null 2>&1 || true
        sleep 0.3
        ui_ok "shell stopped"
    else
        ui_warn "close it yourself; otherwise it stays alive until you log out"
    fi
fi

if [ -f "$SRC/scripts/autostart.sh" ]; then
    if sh "$SRC/scripts/autostart.sh" remove >/dev/null 2>&1; then
        ui_ok "autostart removed"
    fi
elif [ -f "$QS_DIR/scripts/autostart.sh" ]; then
    if sh "$QS_DIR/scripts/autostart.sh" remove >/dev/null 2>&1; then
        ui_ok "autostart removed"
    fi
fi

if [ -f "$SRC/scripts/fish.sh" ]; then
    sh "$SRC/scripts/fish.sh" --remove >/dev/null 2>&1 || true
elif [ -f "$QS_DIR/scripts/fish.sh" ]; then
    sh "$QS_DIR/scripts/fish.sh" --remove >/dev/null 2>&1 || true
fi
ui_ok "fish config cleaned"

if [ -L "$QS_DIR" ]; then
    rm -f "$QS_DIR"
    SHELL_STATE="link removed"
    ui_ok "link removed from $QS_DIR"
elif [ -d "$QS_DIR" ]; then
    rm -rf "$QS_DIR"
    SHELL_STATE="removed"
    ui_ok "shell removed from $QS_DIR"
else
    ui_info "no shell installed in $QS_DIR"
fi

ui_step "Settings and data"
if [ "$KEEP_SETTINGS" = 1 ]; then
    SETTINGS_STATE="kept"
    ui_info "settings kept in $CONFIG_HOME/selene"
else
    rm -rf "$CONFIG_HOME/selene"
    ui_ok "settings removed"
fi

rm -rf "$STATE_DIR" "$CACHE_DIR"
ui_ok "state and cache removed"

rm -f "$DATA_HOME/applications/selene.desktop"
ui_ok "Nexus entry removed from the launcher"

ui_step "niri"
latest_bak=$(ls -1t "$NIRI_DIR"/config.kdl.bak.* 2>/dev/null | head -n 1 || true)
if [ -n "$latest_bak" ]; then
    ui_info "backup available: $(ui_tilde "$latest_bak")"
    if [ "$RESTORE_NIRI" = 1 ] || ui_yesno "Restore that backup as config.kdl?"; then
        cp "$latest_bak" "$NIRI_DIR/config.kdl"
        NIRI_STATE="restored from $(basename "$latest_bak")"
        ui_ok "config.kdl restored"
        if command -v niri >/dev/null 2>&1; then
            if niri validate -c "$NIRI_DIR/config.kdl" >/dev/null 2>&1; then
                ui_ok "niri validate: config is valid"
            else
                ui_warn "niri validate failed; check $NIRI_DIR/config.kdl"
            fi
        fi
    else
        ui_info "config.kdl left as it is"
    fi
else
    ui_info "no backup to restore"
fi

ui_step "Summary"
ui_box_open
ui_box_kv "shell" "$SHELL_STATE"
ui_box_kv "settings" "$SETTINGS_STATE"
ui_box_kv "state" "removed"
ui_box_kv "niri" "$NIRI_STATE"
ui_box_close

printf '\n'
ui_info "the packages themselves are still installed; remove them by hand"
ui_info "enter niri without the shell:  niri-session (systemd/dinit)"
ui_info "or:  dbus-run-session -- niri (OpenRC/runit)"
printf '\n'
