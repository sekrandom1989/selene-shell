#!/bin/sh
set -eu

SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$SELF_DIR/ui.sh"

FORCE=0
DRY=0
REMOVE=0

for arg in "$@"; do
    case "$arg" in
        --force) FORCE=1 ;;
        --dry-run) DRY=1 ;;
        --remove) REMOVE=1 ;;
        -h|--help)
            printf 'usage: %s [--force] [--dry-run] [--remove]\n' "$0"
            exit 0
            ;;
        *) ui_fail "unknown option: $arg"; exit 1 ;;
    esac
done

DEST="${XDG_CONFIG_HOME:-$HOME/.config}/fish"
CONF="$DEST/config.fish"
BLOCK="$DEST/conf.d/selene.fish"

strip_file() {
    f="$1"
    [ -f "$f" ] || return 0
    tmp="$f.selene.$$"
    awk -v b="# >>> selene >>>" -v e="# <<< selene <<<" '
        $0 == b { skip = 1; next }
        $0 == e { skip = 0; next }
        skip { next }
        /^if status is-interactive$/ { buf = $0 ORS; collecting = 1; next }
        collecting {
            buf = buf $0 ORS
            if ($0 == "end") {
                if (buf ~ /abbr -a upd/ && buf ~ /pacman -Syu/) {
                    collecting = 0
                    buf = ""
                    next
                }
                printf "%s", buf
                collecting = 0
                buf = ""
            }
            next
        }
        { print }
    ' "$f" > "$tmp"
    if cmp -s "$f" "$tmp"; then
        rm -f "$tmp"
    else
        cp "$f" "$f.bak.$(date +%s)"
        cat "$tmp" > "$f"
        rm -f "$tmp"
    fi
}

if [ "$REMOVE" = 1 ]; then
    if [ "$DRY" = 1 ]; then
        ui_info "would remove $BLOCK and old selene blocks"
    else
        strip_file "$CONF"
        rm -f "$BLOCK"
        rmdir "$DEST/conf.d" 2>/dev/null || true
        ui_ok "selene fish config removed"
    fi
    exit 0
fi

command -v fish >/dev/null 2>&1 || ui_warn "fish is not installed; the config will be ready anyway"

if [ "$DRY" = 1 ]; then
    ui_ok "would write $BLOCK"
    exit 0
fi

mkdir -p "$DEST/conf.d"
strip_file "$CONF"

cat > "$BLOCK" <<'FISH'
if status is-interactive
    set -g fish_greeting
    set -g fish_prompt_pwd_dir_length 0

    abbr -a ll 'ls -lh'
    abbr -a la 'ls -lah'
    abbr -a lt 'ls -lth --group-directories-first'
    abbr -a .. 'cd ..'
    abbr -a ... 'cd ../..'

    abbr -a gs 'git status -sb'
    abbr -a ga 'git add'
    abbr -a gc 'git commit'
    abbr -a gd 'git diff'
    abbr -a gl 'git log --oneline --graph --decorate -20'
    abbr -a gp 'git push'

    if command -q dnf
        abbr -a upd 'sudo dnf upgrade'
    else
        abbr -a upd 'sudo pacman -Syu'
    end

    command -q fastfetch; and fastfetch
end
FISH

ui_ok "fish: $BLOCK"
