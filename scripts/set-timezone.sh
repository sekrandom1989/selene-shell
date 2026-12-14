#!/bin/sh
set -eu

zone="${1:-}"

case "$zone" in
    ""|/*|*..*) exit 2 ;;
esac

[ -f "/usr/share/zoneinfo/$zone" ] || exit 3

ln -sf "/usr/share/zoneinfo/$zone" /etc/localtime
printf '%s\n' "$zone" >/etc/timezone

if command -v hwclock >/dev/null 2>&1; then
    hwclock --systohc 2>/dev/null || true
fi

printf '%s\n' "$zone"
