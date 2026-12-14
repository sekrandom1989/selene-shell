#!/bin/sh
set -eu

DIR="${XDG_CACHE_HOME:-$HOME/.cache}/selene/clip"
mkdir -p "$DIR" 2>/dev/null || exit 0
command -v magick >/dev/null 2>&1 || exit 0
command -v cliphist >/dev/null 2>&1 || exit 0

for id in "$@"; do
    out="$DIR/$id.png"
    [ -s "$out" ] && continue
    tmp="$out.$$"
    if cliphist decode "$id" 2>/dev/null |
        magick - -thumbnail 96x96^ -gravity center -extent 96x96 -strip "png:$tmp" 2>/dev/null; then
        mv -f "$tmp" "$out" 2>/dev/null || rm -f "$tmp"
    else
        rm -f "$tmp"
    fi
done
