#!/usr/bin/env python3
import argparse
import json
import os
import re
import shutil
import sys

CONFIG = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")

KITTY = {
    "background": "surfaceContainerLowest",
    "foreground": "onSurface",
    "selection_background": "primary",
    "selection_foreground": "onPrimary",
    "cursor": "primary",
    "cursor_text_color": "onPrimary",
    "url_color": "secondary",
    "visual_bell_color": "error",
    "tab_bar_background": "surfaceContainerLow",
    "active_tab_background": "primary",
    "active_tab_foreground": "onPrimary",
    "inactive_tab_background": "surfaceContainer",
    "inactive_tab_foreground": "onSurfaceVariant",
    "active_border_color": "primary",
    "inactive_border_color": "outlineVariant",
}

GTK3 = {
    "theme_fg_color": "onSurface",
    "theme_text_color": "onSurface",
    "theme_selected_bg_color": "primary",
    "theme_selected_fg_color": "onPrimary",
    "insensitive_bg_color": "surfaceContainerLow",
    "insensitive_fg_color": "onSurfaceVariant",
    "insensitive_base_color": "surfaceContainerLowest",
    "theme_unfocused_bg_color": "surface",
    "theme_unfocused_fg_color": "onSurface",
    "theme_unfocused_text_color": "onSurface",
    "theme_unfocused_base_color": "surfaceContainerLowest",
    "theme_unfocused_selected_bg_color": "primaryContainer",
    "theme_unfocused_selected_fg_color": "onPrimaryContainer",
    "borders": "outlineVariant",
    "unfocused_borders": "outlineVariant",
    "warning_color": "tertiary",
    "error_color": "error",
    "success_color": "primary",
    "link_color": "primary",
    "wm_title": "onSurface",
    "wm_unfocused_title": "onSurfaceVariant",
    "wm_bg": "surfaceContainerLow",
    "wm_bg_unfocused": "surface",
    "wm_borders_edge": "outlineVariant",
    "content_view_bg": "surfaceContainerLowest",
    "text_view_bg": "surfaceContainerLowest",
    "accent_color": "primary",
    "accent_bg_color": "primary",
    "accent_fg_color": "onPrimary",
    "theme_bg_color": "surface",
    "theme_base_color": "surfaceContainerLowest",
}

GTK4 = {
    "accent_color": "primary",
    "accent_bg_color": "primary",
    "accent_fg_color": "onPrimary",
    "destructive_color": "error",
    "destructive_bg_color": "error",
    "destructive_fg_color": "onError",
    "success_color": "primary",
    "success_bg_color": "primary",
    "success_fg_color": "onPrimary",
    "warning_color": "tertiary",
    "warning_bg_color": "tertiary",
    "warning_fg_color": "onTertiary",
    "error_color": "error",
    "error_bg_color": "errorContainer",
    "error_fg_color": "onErrorContainer",
    "window_fg_color": "onSurface",
    "view_fg_color": "onSurface",
    "headerbar_fg_color": "onSurface",
    "headerbar_border_color": "outlineVariant",
    "headerbar_backdrop_color": "surface",
    "headerbar_shade_color": "outlineVariant",
    "card_fg_color": "onSurface",
    "dialog_fg_color": "onSurface",
    "popover_fg_color": "onSurface",
    "headerbar_bg_color": "surfaceContainerLow",
    "sidebar_bg_color": "surfaceContainerLow",
    "secondary_sidebar_bg_color": "surface",
    "dialog_bg_color": "surfaceContainerHigh",
    "popover_bg_color": "surfaceContainerHigh",
    "borders": "outlineVariant",
    "shade_color": "surfaceContainerHighest",
    "window_bg_color": "surface",
    "view_bg_color": "surfaceContainerLowest",
    "card_bg_color": "surfaceContainerLowest",
}

WAYBAR = {
    "bg": "surface",
    "bg_low": "surfaceContainerLowest",
    "bg_alt": "surfaceContainerLow",
    "bg_high": "surfaceContainer",
    "bg_highest": "surfaceContainerHighest",
    "border": "outlineVariant",
    "border_strong": "outline",
    "fg": "onSurface",
    "fg_dim": "onSurfaceVariant",
    "primary": "primary",
    "on_primary": "onPrimary",
    "primary_ctr": "primaryContainer",
    "on_primary_ctr": "onPrimaryContainer",
    "secondary": "secondary",
    "on_secondary": "onSecondary",
    "secondary_ctr": "secondaryContainer",
    "on_secondary_ctr": "onSecondaryContainer",
    "tertiary": "tertiary",
    "on_tertiary": "onTertiary",
    "tertiary_ctr": "tertiaryContainer",
    "on_tertiary_ctr": "onTertiaryContainer",
    "error": "error",
    "on_error": "onError",
    "error_ctr": "errorContainer",
    "on_error_ctr": "onErrorContainer",
}

ROFI = {
    "bg-base": "surface",
    "bg-surface": "surfaceContainerLow",
    "bg-field": "surfaceContainerHigh",
    "bg-selected": "primaryContainer",
    "fg-main": "onSurface",
    "fg-bright": "onSurface",
    "fg-muted": "onSurfaceVariant",
    "fg-selected": "onPrimaryContainer",
    "accent": "primary",
    "accent-soft": "secondary",
    "accent-alt": "tertiary",
    "outline-soft": "outlineVariant",
    "outline": "outline",
    "hairline": "outlineVariant",
    "on-accent": "onPrimary",
    "error": "error",
}

WLOGUT = {
    "wl_surface": "surfaceContainerLow",
    "wl_fg": "onSurface",
    "wl_border": "outlineVariant",
    "wl_accent": "primary",
    "wl_accent_ctr": "primaryContainer",
    "wl_on_accent": "onPrimaryContainer",
}

NIRI_KEYS = {
    "active-color": "primary",
    "inactive-color": "outlineVariant",
    "urgent-color": "error",
}

def read(path):
    try:
        with open(path, "r", encoding="utf-8") as fh:
            return fh.read()
    except FileNotFoundError:
        return None

def write(path, text, dry):
    old = read(path)
    if old == text:
        return False
    if dry:
        print("[dry] escribiría %s" % path)
        return True
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write(text)
    os.replace(tmp, path)
    print("actualizado %s" % path)
    return True

def sub_defines(text, mapping, cols):
    def repl(m):
        name = m.group(2)
        role = mapping.get(name)
        if not role or role not in cols:
            return m.group(0)
        return "%s%s%s#%s%s" % (m.group(1), name, m.group(3), cols[role], m.group(5))

    return re.sub(r"^(\s*@define-color\s+)([\w-]+)(\s+)([^;]+)(;)", repl, text, flags=re.M)

def sub_kv(text, mapping, cols):
    def repl(m):
        key = m.group(2)
        role = mapping.get(key)
        if not role or role not in cols:
            return m.group(0)
        return "%s%s%s#%s" % (m.group(1), key, m.group(3), cols[role])

    return re.sub(r"^(\s*)([A-Za-z0-9_]+)(\s+)(?:#[0-9a-fA-F]{3,8})\s*$", repl, text, flags=re.M)

def sub_rasi(text, mapping, cols):
    def repl(m):
        key = m.group(1)
        role = mapping.get(key)
        if not role or role not in cols:
            return m.group(0)
        return "%s: #%s;" % (key, cols[role])

    return re.sub(r"([\w-]+)\s*:\s*#[0-9a-fA-F]{3,8}\s*;", repl, text)

def sub_niri(text, cols):
    text = re.sub(
        r'((?:active|inactive|urgent)-color)\s+"?#[0-9a-fA-F]{6}"?',
        lambda m: '%s "%s"' % (m.group(1), "#" + cols[NIRI_KEYS[m.group(1)]]),
        text,
    )
    text = re.sub(
        r'(shadow\s*\{[^}]*?color\s+)"#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?"',
        lambda m: '%s"#%s%s"' % (m.group(1), cols["surfaceContainerLowest"], m.group(2) or "aa"),
        text,
        flags=re.S,
    )
    return text

def kitty_text(cols):
    lines = []
    for key, role in KITTY.items():
        if role in cols:
            lines.append("%s #%s" % (key, cols[role]))
    for i in range(16):
        role = "term%d" % i
        if role in cols:
            lines.append("color%d #%s" % (i, cols[role]))
    return "\n".join(lines) + "\n"

def ensure_kitty(cfg, cols, dry):
    conf = os.path.join(cfg, "kitty", "kitty.conf")
    text = read(conf)
    fish = shutil.which("fish")
    if text is None:
        lines = ["include colors.conf"]
        if fish:
            lines.append("shell %s" % fish)
        write(conf, "\n".join(lines) + "\n", dry)
        return
    changed = text
    if not re.search(r"^\s*include\s+.*colors(?:\.conf)?\s*$", changed, re.M):
        if changed and not changed.endswith("\n"):
            changed += "\n"
        changed += "include colors.conf\n"
    if fish and not re.search(r"^\s*shell\s+", changed, re.M):
        if changed and not changed.endswith("\n"):
            changed += "\n"
        changed += "shell %s\n" % fish
    if changed != text:
        write(conf, changed, dry)

def gtk_text(mapping, cols):
    lines = []
    for name, role in mapping.items():
        if role in cols:
            lines.append("@define-color %s #%s;" % (name, cols[role]))
    return "\n".join(lines) + "\n"

def ensure_import(path, target, dry):
    text = read(path)
    if text is None:
        text = ""
    if re.search(r'@import\s+(?:url\()?["\']?[^"\')]*%s' % re.escape(target), text):
        return
    if text and not text.endswith("\n"):
        text += "\n"
    text += '@import url("%s");\n' % target
    write(path, text, dry)

def niri_theme_text(cols):
    return """layout {
    focus-ring {
        active-color "#%(primary)s"
        inactive-color "#%(outlineVariant)s"
        urgent-color "#%(error)s"
    }
    border {
        active-color "#%(primary)s"
        inactive-color "#%(outlineVariant)s"
        urgent-color "#%(error)s"
    }
}
""" % cols

def ensure_niri(cfg, cols, dry):
    niri = os.path.join(cfg, "niri")
    theme_path = os.path.join(niri, "theme.kdl")
    config_path = os.path.join(niri, "config.kdl")
    base_path = os.path.join(niri, "config.base.kdl")
    theme = read(theme_path)
    base = read(base_path)
    config = read(config_path)
    if base is not None:
        if theme is not None:
            new = sub_niri(theme, cols)
            if write(theme_path, new, dry):
                write(config_path, base + new, dry)
        return
    if config is None:
        return
    new_theme = niri_theme_text(cols) if theme is None else sub_niri(theme, cols)
    write(theme_path, new_theme, dry)
    if not re.search(r'^\s*include\s+"?theme\.kdl"?\s*$', config, re.M):
        write(config_path, 'include "theme.kdl"\n' + config, dry)

def mako_text(cols):
    return """background-color=#%(surfaceContainerLow)s
text-color=#%(onSurface)s
border-color=#%(primary)s
progress-color=over #%(tertiary)s

[urgency=critical]
background-color=#%(errorContainer)s
text-color=#%(onErrorContainer)s
border-color=#%(error)s

[urgency=low]
text-color=#%(onSurfaceVariant)s
border-color=#%(outlineVariant)s
""" % cols

def wlogout_text(cols):
    c = cols["surfaceContainerLowest"]
    r, g, b = int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16)
    return (
        "@define-color wl_window rgba(%d, %d, %d, 0.88);\n" % (r, g, b)
        + "@define-color wl_surface #%s;\n" % cols["surfaceContainerLow"]
        + "@define-color wl_fg #%s;\n" % cols["onSurface"]
        + "@define-color wl_border #%s;\n" % cols["outlineVariant"]
        + "@define-color wl_accent #%s;\n" % cols["primary"]
        + "@define-color wl_accent_ctr #%s;\n" % cols["primaryContainer"]
        + "@define-color wl_on_accent #%s;\n" % cols["onPrimaryContainer"]
    )

def kitty_colors(orig, cols):
    text = orig if orig else ""
    text = sub_kv(text, KITTY, cols)
    def repl(m):
        idx = int(m.group(2))
        role = "term%d" % idx
        if role not in cols:
            return m.group(0)
        return "%scolor%d%s#%s" % (m.group(1), idx, m.group(3), cols[role])

    return re.sub(r"^(\s*)(?:color|colour)(\d{1,2})(\s+)(?:#[0-9a-fA-F]{3,8})\s*$", repl, text, flags=re.M)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--scheme", default=os.path.expandvars(
        "$XDG_STATE_HOME/selene/scheme.json"
        if os.environ.get("XDG_STATE_HOME")
        else "~/.local/state/selene/scheme.json"))
    ap.add_argument("--config-dir", default=CONFIG)
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--skip-niri", action="store_true")
    args = ap.parse_args()

    scheme_path = os.path.expanduser(args.scheme)
    data = json.load(open(scheme_path))
    cols = data["colours"]
    cfg = os.path.expanduser(args.config_dir)
    dry = args.dry_run

    def p(rel):
        return os.path.join(cfg, rel)

    text = read(p("kitty/colors.conf"))
    write(p("kitty/colors.conf"), kitty_text(cols) if text is None else kitty_colors(text, cols), dry)
    ensure_kitty(cfg, cols, dry)

    write(p("gtk-3.0/selene.css"), gtk_text(GTK3, cols), dry)
    write(p("gtk-4.0/selene.css"), gtk_text(GTK4, cols), dry)
    ensure_import(p("gtk-3.0/gtk.css"), "selene.css", dry)
    ensure_import(p("gtk-4.0/gtk.css"), "selene.css", dry)
    for rel, mapping in (
        ("gtk-3.0/gtk.css", GTK3),
        ("gtk-4.0/gtk.css", GTK4),
        ("gtk-4.0/gtk-dark.css", GTK4),
        ("gtk-4.0/libadwaita.css", GTK4),
        ("gtk-4.0/libadwaita-tweaks.css", GTK4),
    ):
        text = read(p(rel))
        if text is not None:
            write(p(rel), sub_defines(text, mapping, cols), dry)

    text = read(p("waybar/colors.css"))
    if text is not None:
        write(p("waybar/colors.css"), sub_defines(text, WAYBAR, cols), dry)

    text = read(p("rofi/colors.rasi"))
    if text is not None:
        write(p("rofi/colors.rasi"), sub_rasi(text, ROFI, cols), dry)

    if os.path.exists(p("wlogout/colors.css")):
        write(p("wlogout/colors.css"), wlogout_text(cols), dry)

    if os.path.exists(p("mako")):
        write(p("mako/colors.conf"), mako_text(cols), dry)

    if not args.skip_niri:
        ensure_niri(cfg, cols, dry)

    return 0

if __name__ == "__main__":
    sys.exit(main())
