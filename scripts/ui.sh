#!/bin/sh

esc=$(printf '\033')
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != "dumb" ]; then
    c_reset="${esc}[0m"
    c_bold="${esc}[1m"
    c_dim="${esc}[2m"
    c_acc="${esc}[38;5;79m"
    c_ok="${esc}[38;5;78m"
    c_warn="${esc}[38;5;214m"
    c_err="${esc}[38;5;203m"
    c_mut="${esc}[38;5;245m"
else
    c_reset=""
    c_bold=""
    c_dim=""
    c_acc=""
    c_ok=""
    c_warn=""
    c_err=""
    c_mut=""
fi

UI_W=53
UI_LINE=$(printf '%*s' "$UI_W" '' | tr ' ' '-')
UI_LINE=$(printf '%s' "$UI_LINE" | sed 's/-/─/g')

ui_box_open() {
    printf '\n  %s╭%s╮%s\n' "$c_mut" "$UI_LINE" "$c_reset"
}

ui_box_close() {
    printf '  %s╰%s╯%s\n' "$c_mut" "$UI_LINE" "$c_reset"
}

ui_box_line() {
    printf '  %s│%s %-*s %s│%s\n' "$c_mut" "$c_reset" $((UI_W - 2)) "$1" "$c_mut" "$c_reset"
}

ui_box_kv() {
    printf '  %s│%s %-11s %-*.*s %s│%s\n' "$c_mut" "$c_reset" "$1" $((UI_W - 14)) $((UI_W - 14)) "$2" "$c_mut" "$c_reset"
}

ui_tilde() {
    printf '%s' "$1" | sed "s#^$HOME#~#"
}

ui_banner() {
    ui_box_open
    printf '  %s│%s %s%-*s%s %s│%s\n' "$c_mut" "$c_reset" "$c_bold" $((UI_W - 2)) "$1" "$c_reset" "$c_mut" "$c_reset"
    shift
    for line in "$@"; do
        printf '  %s│%s %s%-*s%s %s│%s\n' "$c_mut" "$c_reset" "$c_mut" $((UI_W - 2)) "$line" "$c_reset" "$c_mut" "$c_reset"
    done
    ui_box_close
}

ui_step() {
    printf '\n%s▸%s %s%s%s\n' "$c_acc" "$c_reset" "$c_bold" "$1" "$c_reset"
}

ui_ok() {
    printf '  %s✔%s %s\n' "$c_ok" "$c_reset" "$1"
}

ui_info() {
    printf '  %s·%s %s\n' "$c_mut" "$c_reset" "$1"
}

ui_warn() {
    printf '  %s!%s %s\n' "$c_warn" "$c_reset" "$1"
}

ui_fail() {
    printf '  %s✖%s %s\n' "$c_err" "$c_reset" "$1" >&2
}

ui_ask() {
    printf '  %s?%s %s %s[%s]%s ' "$c_acc" "$c_reset" "$1" "$c_mut" "$2" "$c_reset"
}

ui_yesno() {
    [ "${YES:-0}" = 1 ] && return 0
    [ -t 0 ] || return 1
    ui_ask "$1" "y/N"
    read -r ui_ans
    case "$ui_ans" in
        y|Y|yes|YES|s|S) return 0 ;;
    esac
    return 1
}

ui_yesno_default() {
    [ "${YES:-0}" = 1 ] && return 0
    [ -t 0 ] || return 1
    ui_ask "$1" "Y/n"
    read -r ui_ans
    case "$ui_ans" in
        n|N|no|NO) return 1 ;;
    esac
    return 0
}
