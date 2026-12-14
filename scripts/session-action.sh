#!/bin/sh
set -- "$1"

if command -v systemctl >/dev/null 2>&1; then
    exec systemctl "$1"
fi

if command -v loginctl >/dev/null 2>&1; then
    case "$1" in
        poweroff|reboot|suspend|hibernate|hybrid-sleep|suspend-then-hibernate)
            exec loginctl "$1"
            ;;
    esac
fi

case "$1" in
    poweroff) exec poweroff ;;
    reboot) exec reboot ;;
    suspend) exec zzz ;;
    hibernate) exec Zzz ;;
esac

echo "session-action: unknown action: $1" >&2
exit 1
