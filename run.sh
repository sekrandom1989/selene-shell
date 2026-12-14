#!/bin/sh
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

kill_same_session() {
    name="$1"
    mine=$(readlink /proc/self/ns/session 2>/dev/null || true)
    [ -n "$mine" ] || return 0
    for pid in $(pgrep -x "$name" 2>/dev/null || true); do
        theirs=$(readlink "/proc/$pid/ns/session" 2>/dev/null || true)
        if [ "$mine" = "$theirs" ]; then
            kill "$pid" 2>/dev/null || true
        fi
    done
}

kill_same_session mako

ensure_audio() {
    [ -d /run/systemd/system ] && return 0
    command -v pipewire >/dev/null 2>&1 || return 0

    if ! pgrep -x pipewire >/dev/null 2>&1; then
        setsid pipewire >/dev/null 2>&1 </dev/null &
        i=0
        while [ "$i" -lt 20 ] && ! pgrep -x pipewire >/dev/null 2>&1; do
            sleep 0.1
            i=$((i + 1))
        done
    fi
    if command -v wireplumber >/dev/null 2>&1 &&
        ! pgrep -x wireplumber >/dev/null 2>&1; then
        setsid wireplumber >/dev/null 2>&1 </dev/null &
    fi
    if [ -f /usr/share/pipewire/pipewire-pulse.conf ] &&
        ! pgrep -f 'pipewire-pulse.conf' >/dev/null 2>&1; then
        setsid pipewire -c pipewire-pulse.conf >/dev/null 2>&1 </dev/null &
    fi
}
ensure_audio

ensure_clipboard() {
    command -v cliphist >/dev/null 2>&1 || return 0
    command -v wl-paste >/dev/null 2>&1 || return 0
    pgrep -f 'wl-paste --watch cliphist store' >/dev/null 2>&1 && return 0
    setsid wl-paste --watch cliphist store >/dev/null 2>&1 </dev/null &
}
ensure_clipboard

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/selene"
if [ -f "$STATE_DIR/wallpaper" ] && ! pgrep -x swaybg >/dev/null 2>&1 && ! pgrep -x mpvpaper >/dev/null 2>&1; then
    if [ -f "$STATE_DIR/scheme.json" ]; then
        sh "$DIR/scripts/set-wallpaper.sh" --restore --no-scheme >/dev/null 2>&1 &
    else
        sh "$DIR/scripts/set-wallpaper.sh" --restore >/dev/null 2>&1 &
    fi
fi

export QT_QPA_PLATFORM=wayland
gtk_theme_plugin=""
for d in /usr/lib/qt6/plugins/platformthemes /usr/lib64/qt6/plugins/platformthemes /usr/lib/qt/plugins/platformthemes; do
    if [ -f "$d/libqgtk3.so" ]; then
        gtk_theme_plugin="$d/libqgtk3.so"
        break
    fi
done
if [ -n "$gtk_theme_plugin" ]; then
    export QT_QPA_PLATFORMTHEME=gtk3
else
    export QT_QPA_PLATFORMTHEME=""
fi
export FONTCONFIG_FILE="$DIR/fonts.conf"

if [ -z "$DBUS_SESSION_BUS_ADDRESS" ] || ! dbus-send --session --dest=org.freedesktop.DBus --type=method_call --print-reply /org/freedesktop/DBus org.freedesktop.DBus.ListNames >/dev/null 2>&1; then
    exec dbus-run-session -- qs -n -c selene "$@"
fi

exec qs -n -c selene "$@"
