#!/bin/sh
set -u

best=""
playing=""
titled=""
first=""

for p in $(playerctl -l 2>/dev/null); do
    case "$p" in
        *playerctld*) continue ;;
    esac
    [ -n "$first" ] || first="$p"
    info=$(playerctl -p "$p" metadata --format '{{status}}|{{title}}' 2>/dev/null) || continue
    status=${info%%|*}
    title=${info#*|}
    [ -n "$title" ] && [ -z "$titled" ] && titled="$p"
    if [ "$status" = "Playing" ]; then
        [ -n "$playing" ] || playing="$p"
        if [ -n "$title" ]; then
            best="$p"
            break
        fi
    fi
done

if [ -n "$best" ]; then
    printf '%s\n' "$best"
elif [ -n "$playing" ]; then
    printf '%s\n' "$playing"
elif [ -n "$titled" ]; then
    printf '%s\n' "$titled"
elif [ -n "$first" ]; then
    printf '%s\n' "$first"
fi
