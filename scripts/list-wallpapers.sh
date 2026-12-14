#!/bin/sh
dir="${1:-$HOME/Pictures}"
thumbs="${2:-${XDG_CACHE_HOME:-$HOME/.cache}/selene/wallpapers}"

if [ ! -d "$dir" ]; then
    if command -v xdg-user-dir >/dev/null 2>&1; then
        p=$(xdg-user-dir PICTURES 2>/dev/null || true)
        [ -n "${p:-}" ] && [ "$p" != "$HOME" ] && [ -d "$p" ] && dir="$p"
    fi
fi

if [ ! -d "$dir" ]; then
    for d in "$HOME/Pictures" "$HOME/Imagenes" "$HOME/Imágenes" "$HOME/Images"; do
        [ -d "$d" ] && dir="$d" && break
    done
fi

[ -d "$dir" ] || exit 0
mkdir -p "$thumbs" 2>/dev/null || true

thumb_for() {
    hash=$(printf '%s' "$1" | md5sum | cut -d' ' -f1)
    out="$thumbs/$hash.jpg"
    if [ ! -s "$out" ]; then
        if [ -n "$2" ]; then
            command -v magick >/dev/null 2>&1 &&
                magick "$1[0]" -resize 480x "$out" >/dev/null 2>&1 || rm -f "$out"
        else
            command -v ffmpeg >/dev/null 2>&1 &&
                ffmpeg -y -ss 1 -i "$1" -frames:v 1 -vf "scale=480:-2" "$out" \
                    >/dev/null 2>&1 || rm -f "$out"
        fi
    fi
    [ -s "$out" ] && printf '%s' "$out"
}

for f in "$dir"/*; do
    [ -f "$f" ] || continue
    ext=$(printf '%s' "${f##*.}" | tr 'A-Z' 'a-z')
    case "$ext" in
        png|jpg|jpeg|webp|bmp)
            case "$(magick identify -format '%m' "$f" 2>/dev/null)" in
                PNG|JPEG|BMP|GIF) printf 'img|%s|%s|%s\n' "$f" "$f" "$(basename "$f")" ;;
                *)
                    printf 'img|%s|%s|%s\n' "$f" "$(thumb_for "$f" convert)" "$(basename "$f")"
                    ;;
            esac
            ;;
        gif|mp4|mkv|webm|mov|avi)
            printf 'vid|%s|%s|%s\n' "$f" "$(thumb_for "$f" "")" "$(basename "$f")"
            ;;
    esac
done
