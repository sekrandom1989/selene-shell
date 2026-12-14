#!/bin/sh
set -u

SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/selene"
SCHEME="$STATE_DIR/scheme.json"
MODE_FILE="$STATE_DIR/mode"
WALL_STATE="$STATE_DIR/wallpaper"
CACHE_WALL="${XDG_CACHE_HOME:-$HOME/.cache}/current_wallpaper"
THUMB_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/selene/wallpapers"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"

mkdir -p "$STATE_DIR" "$THUMB_DIR" 2>/dev/null || true

wall=""
mode=""
while [ $# -gt 0 ]; do
    case "$1" in
        --mode) mode="${2:-}"; shift 2 ;;
        --mode=*) mode="${1#--mode=}"; shift ;;
        *) wall="$1"; shift ;;
    esac
done

if [ -n "$mode" ]; then
    printf '%s\n' "$mode" > "$MODE_FILE"
fi
[ -n "$mode" ] || mode=$(cat "$MODE_FILE" 2>/dev/null) || mode="auto"

if [ -z "$wall" ]; then
    [ -f "$WALL_STATE" ] && wall=$(head -n1 "$WALL_STATE" 2>/dev/null)
    [ -n "${wall:-}" ] || { [ -f "$CACHE_WALL" ] && wall=$(head -n1 "$CACHE_WALL" 2>/dev/null); }
fi
[ -n "${wall:-}" ] && [ -f "$wall" ] || { echo "scheme.sh: no wallpaper" >&2; exit 1; }

case "$(printf '%s' "${wall##*.}" | tr 'A-Z' 'a-z')" in
    gif|mp4|mkv|webm|mov|avi)
        hash=$(printf '%s' "$wall" | md5sum | cut -d' ' -f1)
        frame="$THUMB_DIR/$hash.frame.png"
        if [ ! -s "$frame" ] || [ "$wall" -nt "$frame" ]; then
            command -v ffmpeg >/dev/null 2>&1 || { echo "scheme.sh: ffmpeg is missing" >&2; exit 1; }
            ffmpeg -y -ss 2 -i "$wall" -frames:v 1 -vf "scale=480:-2" "$frame" \
                >/dev/null 2>&1 || { rm -f "$frame"; exit 1; }
        fi
        img="$frame"
        ;;
    *) img="$wall" ;;
esac

command -v python3 >/dev/null 2>&1 || exit 1
command -v magick >/dev/null 2>&1 || exit 1

python3 "$SELF_DIR/palette.py" --image "$img" --mode "$mode" --out "$SCHEME" || exit 1
if ! python3 "$SELF_DIR/recolour.py" --scheme "$SCHEME"; then
    echo "scheme.sh: could not repaint kitty, GTK and niri" >&2
fi

pkill -SIGUSR1 -x kitty >/dev/null 2>&1 || true
command -v makoctl >/dev/null 2>&1 && makoctl reload >/dev/null 2>&1
if [ -f "$CONFIG_DIR/niri/config.kdl" ]; then
    touch "$CONFIG_DIR/niri/config.kdl" 2>/dev/null || true
fi

scheme_mode=$(python3 - "$SCHEME" <<'PY' 2>/dev/null
import json, sys
try:
    print(json.load(open(sys.argv[1])).get("mode", "dark"))
except Exception:
    print("dark")
PY
)
if command -v gsettings >/dev/null 2>&1; then
    gsettings set org.gnome.desktop.interface icon-theme "Papirus-Dark" 2>/dev/null || true
    if [ "$scheme_mode" = "light" ]; then
        gsettings set org.gnome.desktop.interface color-scheme "prefer-light" 2>/dev/null || true
        gsettings set org.gnome.desktop.interface gtk-theme "Adwaita" 2>/dev/null || true
    else
        gsettings set org.gnome.desktop.interface color-scheme "prefer-dark" 2>/dev/null || true
        gsettings set org.gnome.desktop.interface gtk-theme "Adwaita-dark" 2>/dev/null || true
    fi
fi

seed=$(python3 - "$SCHEME" <<'PY' 2>/dev/null
import json, sys
try:
    d = json.load(open(sys.argv[1]))
    print(d.get("seed", "") + " · " + d.get("mode", ""))
except Exception:
    pass
PY
)
