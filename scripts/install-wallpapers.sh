#!/bin/sh
set -eu

SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$SELF_DIR/ui.sh"

SRC_DIRS=""
if [ -d "$SELF_DIR/../assets/wallpapers" ]; then
    SRC_DIRS="$SELF_DIR/../assets/wallpapers"
fi
if [ -d "$SELF_DIR/../wallpapers" ]; then
    SRC_DIRS="$SRC_DIRS $SELF_DIR/../wallpapers"
fi

DEST=""
FORCE=0
DRY=0
PRINT_DEST=0

while [ $# -gt 0 ]; do
    case "$1" in
        --dir)
            [ $# -ge 2 ] || { printf 'missing path for --dir\n' >&2; exit 1; }
            DEST="$2"
            shift
            ;;
        --force) FORCE=1 ;;
        --dry-run) DRY=1 ;;
        --print-dest) PRINT_DEST=1 ;;
        -h|--help)
            printf 'usage: %s [--dir PATH] [--force] [--dry-run] [--print-dest]\n' "$0"
            exit 0
            ;;
        *) printf 'unknown option: %s\n' "$1" >&2; exit 1 ;;
    esac
    shift
done

[ -n "$SRC_DIRS" ] || { ui_fail "cannot find a wallpapers folder" >&2; exit 1; }

XDG_PIC=""
if command -v xdg-user-dir >/dev/null 2>&1; then
    p=$(xdg-user-dir PICTURES 2>/dev/null || true)
    [ -n "${p:-}" ] && [ "$p" != "$HOME" ] && XDG_PIC="$p"
fi

if [ -z "$DEST" ] && [ -n "$XDG_PIC" ] && [ -d "$XDG_PIC" ]; then
    DEST="$XDG_PIC"
fi

if [ -z "$DEST" ]; then
    for d in "$HOME/Pictures" "$HOME/Imagenes" "$HOME/Imágenes" "$HOME/Images"; do
        [ -d "$d" ] && DEST="$d" && break
    done
fi

if [ -z "$DEST" ]; then
    DEST="${XDG_PIC:-$HOME/Pictures}"
fi

if [ "$PRINT_DEST" = 1 ]; then
    printf '%s\n' "$DEST"
    exit 0
fi

[ "$DRY" = 1 ] || mkdir -p "$DEST"

ui_info "wallpapers → $DEST"

copied=0
skipped=0
failed=0

seen=""
for dir in $SRC_DIRS; do
    for f in "$dir"/*; do
        [ -f "$f" ] || continue
        name=$(basename "$f")
        case "$seen" in
            *"|$name|"*) continue ;;
        esac
        seen="$seen|$name|"
        out="$DEST/$name"
        if [ -e "$out" ] && [ "$FORCE" != 1 ]; then
            skipped=$((skipped + 1))
            continue
        fi
        if [ "$DRY" = 1 ]; then
            ui_info "$name → $out"
            copied=$((copied + 1))
            continue
        fi
        if cp -f "$f" "$out" 2>/dev/null; then
            copied=$((copied + 1))
        else
            ui_warn "could not copy $name"
            failed=$((failed + 1))
        fi
    done
done

if [ "$failed" -gt 0 ]; then
    ui_warn "$copied copied, $skipped already there, $failed with errors"
else
    ui_ok "$copied copied, $skipped already there"
fi

if [ -n "$DEST" ]; then
    ui_info "pick one with Mod+Shift+D → Wallpapers"
fi
