#!/bin/sh
set -eu

BEGIN="# >>> selene >>>"
END="# <<< selene <<<"

BLOCK="$BEGIN
if [ -z \"\$WAYLAND_DISPLAY\" ] && [ \"\$(tty 2>/dev/null)\" = \"/dev/tty1\" ]; then
    if [ -z \"\$XDG_RUNTIME_DIR\" ]; then
        export XDG_RUNTIME_DIR=\"/run/user/\$(id -u)\"
    fi
    if [ -d /run/systemd/system ]; then
        exec niri-session
    elif command -v dinitctl >/dev/null 2>&1 && pgrep -u \"\$(id -u)\" -x dinit >/dev/null 2>&1; then
        exec dbus-run-session -- niri-session
    else
        exec dbus-run-session -- niri
    fi
fi
$END"

say() { printf '%s\n' "$*"; }

files() {
    printf '%s\n' "$HOME/.bash_profile"
    if command -v zsh >/dev/null 2>&1 || [ -f "$HOME/.zprofile" ]; then
        printf '%s\n' "$HOME/.zprofile"
    fi
}

do_remove_one() {
    f="$1"
    tmp="$f.selene.$$"
    awk -v b="$BEGIN" -v e="$END" '
        $0 == b { skip = 1; next }
        $0 == e { skip = 0; next }
        !skip { print }
    ' "$f" > "$tmp"
    cat "$tmp" > "$f"
    rm -f "$tmp"
}

do_remove() {
    for f in $(files); do
        [ -f "$f" ] || continue
        grep -qF "$BEGIN" "$f" || continue
        do_remove_one "$f"
        say "· autostart → removed from $f"
    done
}

do_install() {
    for f in $(files); do
        mkdir -p "$(dirname "$f")"
        touch "$f"
        grep -qF "$BEGIN" "$f" && do_remove_one "$f"
        printf '\n%s\n' "$BLOCK" >> "$f"
        say "· autostart → $f"
    done
}

case "${1:-}" in
    install) do_install ;;
    remove) do_remove ;;
    status)
        for f in $(files); do
            [ -f "$f" ] || continue
            if grep -qF "$BEGIN" "$f"; then
                say "installed in $f"
            else
                say "not installed in $f"
            fi
        done
        ;;
    -h|--help|"")
        printf 'usage: %s install|remove|status\n' "$0"
        ;;
    *) printf 'unknown option: %s\n' "$1" >&2; exit 1 ;;
esac
