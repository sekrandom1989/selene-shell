#!/bin/sh
set -u

SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
NO_SCHEME=0
for a in "$@"; do
    [ "$a" = "--no-scheme" ] && NO_SCHEME=1
done

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/selene"
STATE_FILE="$STATE_DIR/wallpaper"
CACHE_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/current_wallpaper"

mkdir -p "$STATE_DIR" 2>/dev/null || true

notify() {
    command -v notify-send >/dev/null 2>&1 &&
        notify-send -a selene -u low -t 1500 "Wallpaper" "$1" 2>/dev/null
    return 0
}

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

stop_backend() {
    name="$1"
    pidfile="$STATE_DIR/$name.pid"
    if [ -f "$pidfile" ]; then
        pid=$(cat "$pidfile" 2>/dev/null || true)
        [ -n "${pid:-}" ] && kill "$pid" 2>/dev/null || true
        rm -f "$pidfile"
    fi
    kill_same_session "$name"
}

spawn_backend() {
    name="$1"
    shift
    setsid "$@" >/dev/null 2>&1 </dev/null &
    printf '%s\n' "$!" > "$STATE_DIR/$name.pid" 2>/dev/null || true
}

stop_wallpaper() {
    stop_backend swaybg
    stop_backend mpvpaper
}

apply() {
    file="$1"
    ext=$(printf '%s' "${file##*.}" | tr 'A-Z' 'a-z')
    case "$ext" in
        png|jpg|jpeg|webp|bmp)
            case "$(magick identify -format '%m' "$file" 2>/dev/null)" in
                PNG|JPEG|BMP|GIF|"" ) ;;
                *)
                    converted="${XDG_CACHE_HOME:-$HOME/.cache}/selene/wallpapers/$(printf '%s' "$file" | md5sum | cut -d' ' -f1).png"
                    mkdir -p "${converted%/*}" 2>/dev/null || true
                    [ -s "$converted" ] ||
                         # shellcheck disable=SC1087
                         magick "$file[0]" -resize 1920x "$converted" >/dev/null 2>&1 || true
                    [ -s "$converted" ] && file="$converted"
                    ;;
            esac
            stop_wallpaper
            command -v swaybg >/dev/null 2>&1 || return 0
            spawn_backend swaybg swaybg -i "$file" -m fill
            ;;
        gif|mp4|mkv|webm|mov|avi)
            stop_wallpaper
            command -v mpvpaper >/dev/null 2>&1 || {
                notify "mpvpaper is not installed"
                return 1
            }
            spawn_backend mpvpaper mpvpaper -o "no-audio loop hwdec=auto panscan=1.0" '*' "$file"
            ;;
        *)
            notify "Unsupported format: $ext"
            return 1
            ;;
    esac
}

case "${1:-}" in
    "")
        echo "usage: ${0##*/} <path> | --restore" >&2
        exit 1
        ;;
    --restore)
        saved=""
        [ -f "$STATE_FILE" ] && saved=$(cat "$STATE_FILE" 2>/dev/null)
        [ -n "$saved" ] || { [ -f "$CACHE_FILE" ] && saved=$(cat "$CACHE_FILE" 2>/dev/null); }
        [ -n "$saved" ] && [ -f "$saved" ] || exit 0
        apply "$saved"
        if [ "$NO_SCHEME" -eq 0 ] && [ -x "$SELF_DIR/scheme.sh" ]; then
            setsid sh "$SELF_DIR/scheme.sh" "$saved" >/dev/null 2>&1 </dev/null &
        fi
        ;;
    *)
        file="$1"
        [ -f "$file" ] || {
            notify "File not found: $file"
            exit 1
        }
        file=$(realpath "$file" 2>/dev/null || printf '%s' "$file")
        mkdir -p "$STATE_DIR" "$(dirname "$CACHE_FILE")" 2>/dev/null || true
        printf '%s\n' "$file" > "$STATE_FILE"
        printf '%s\n' "$file" > "$CACHE_FILE"
        apply "$file"
        if [ "$NO_SCHEME" -eq 0 ] && [ -x "$SELF_DIR/scheme.sh" ]; then
            setsid sh "$SELF_DIR/scheme.sh" "$file" >/dev/null 2>&1 </dev/null &
        fi
        ;;
esac
