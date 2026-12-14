#!/bin/sh
set -eu

SRC=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
ROOT="${TMPDIR:-/tmp}/selene-clean-install.$$"
HOME_DIR="$ROOT/home"
CONFIG="$ROOT/config"
STATE="$ROOT/state"
DATA="$ROOT/data"
CACHE="$ROOT/cache"
FAIL=0

cleanup() { rm -rf "$ROOT"; }
trap cleanup EXIT INT TERM

pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAIL=$((FAIL + 1)); }

check() {
    if eval "$2" >/dev/null 2>&1; then pass "$1"; else fail "$1"; fi
}

check_grep() {
    if grep -q -- "$2" "$3" 2>/dev/null; then pass "$1"; else fail "$1"; fi
}

mkdir -p "$HOME_DIR" "$CONFIG" "$STATE/selene" "$DATA" "$CACHE" "$HOME_DIR/Pictures"

printf '%s\n' "$HOME_DIR/Pictures/wall.png" > "$STATE/selene/wallpaper"
if [ -f "$HOME/.local/state/selene/scheme.json" ]; then
    cp "$HOME/.local/state/selene/scheme.json" "$STATE/selene/scheme.json"
    cp "$HOME/.local/state/selene/mode" "$STATE/selene/mode" 2>/dev/null || true
else
    python3 "$SRC/scripts/palette.py" --image "$SRC/wallpapers/Kita.png" \
        --mode dark --out "$STATE/selene/scheme.json" >/dev/null
fi

primary=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['colours']['primary'])" "$STATE/selene/scheme.json")

printf 'clean install into %s\n' "$ROOT"

env -i \
    PATH="$PATH" \
    HOME="$HOME_DIR" \
    XDG_CONFIG_HOME="$CONFIG" \
    XDG_STATE_HOME="$STATE" \
    XDG_DATA_HOME="$DATA" \
    XDG_CACHE_HOME="$CACHE" \
    TERM=dumb \
    sh "$SRC/install.sh" --no-deps --no-wallpapers --no-start --yes >/dev/null 2>&1 \
    || fail "install.sh exited non-zero"

QS="$CONFIG/quickshell/selene"

check "shell.qml installed" "[ -f '$QS/shell.qml' ]"
check "run.sh executable" "[ -x '$QS/run.sh' ]"
check "scripts executable" "[ -x '$QS/scripts/recolour.py' ]"
check "settings.json created" "[ -f '$CONFIG/selene/settings.json' ]"
check "desktop entry created" "[ -f '$DATA/applications/selene.desktop' ]"

check "kitty.conf created" "[ -f '$CONFIG/kitty/kitty.conf' ]"
check_grep "kitty includes colors.conf" 'include colors.conf' "$CONFIG/kitty/kitty.conf"
check_grep "kitty starts fish" '^shell ' "$CONFIG/kitty/kitty.conf"
check_grep "kitty palette applied" "$primary" "$CONFIG/kitty/colors.conf"

check_grep "gtk3 css imports selene" 'selene.css' "$CONFIG/gtk-3.0/gtk.css"
check_grep "gtk3 palette applied" "$primary" "$CONFIG/gtk-3.0/selene.css"
check_grep "gtk4 css imports selene" 'selene.css' "$CONFIG/gtk-4.0/gtk.css"
check_grep "gtk4 palette applied" "$primary" "$CONFIG/gtk-4.0/selene.css"
check_grep "gtk settings theme" 'gtk-theme-name=Adwaita-dark' "$CONFIG/gtk-3.0/settings.ini"

check "niri config created" "[ -f '$CONFIG/niri/config.kdl' ]"
check_grep "niri includes theme" 'include "theme.kdl"' "$CONFIG/niri/config.kdl"
check_grep "niri theme palette" "$primary" "$CONFIG/niri/theme.kdl"
check_grep "niri starts the shell" "$QS/run.sh" "$CONFIG/niri/config.kdl"
check "niri config is valid" "niri validate --config '$CONFIG/niri/config.kdl'"

check "fish block created" "[ -f '$CONFIG/fish/conf.d/selene.fish' ]"
check_grep "fish has aliases" 'abbr -a ll' "$CONFIG/fish/conf.d/selene.fish"

printf 'stale\n' > "$QS/obsolete.qml"
env -i PATH="$PATH" HOME="$HOME_DIR" XDG_CONFIG_HOME="$CONFIG" XDG_STATE_HOME="$STATE" \
    XDG_DATA_HOME="$DATA" XDG_CACHE_HOME="$CACHE" TERM=dumb \
    sh "$SRC/install.sh" --no-deps --no-wallpapers --no-start --yes >/dev/null 2>&1 \
    || fail "second install exited non-zero"

check "second install keeps shell.qml" "[ -f '$QS/shell.qml' ]"
check "second install removes stale files" "[ ! -e '$QS/obsolete.qml' ]"

python3 "$SRC/scripts/palette.py" --image "$SRC/wallpapers/city.jpg" \
    --mode light --out "$STATE/selene/scheme.json" >/dev/null
env -i PATH="$PATH" HOME="$HOME_DIR" XDG_CONFIG_HOME="$CONFIG" XDG_STATE_HOME="$STATE" \
    XDG_DATA_HOME="$DATA" XDG_CACHE_HOME="$CACHE" \
    python3 "$QS/scripts/recolour.py" --scheme "$STATE/selene/scheme.json" >/dev/null 2>&1 \
    || fail "recolour.py exited non-zero"

light_primary=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['colours']['primary'])" "$STATE/selene/scheme.json")
check_grep "recolour updates kitty" "$light_primary" "$CONFIG/kitty/colors.conf"
check_grep "recolour updates gtk3" "$light_primary" "$CONFIG/gtk-3.0/selene.css"
check_grep "recolour updates gtk4" "$light_primary" "$CONFIG/gtk-4.0/selene.css"
check_grep "recolour updates niri" "$light_primary" "$CONFIG/niri/theme.kdl"

check_grep "run.sh enables the gtk icon theme" 'QT_QPA_PLATFORMTHEME=gtk3' "$QS/run.sh"
check_grep "launcher falls back to a generic icon" 'application-x-executable' "$QS/Launcher.qml"
check_grep "session menu is a centered card" 'id: card' "$QS/Session.qml"
check_grep "session menu dims the backdrop" 'root.theme.scrim' "$QS/Session.qml"
check_grep "session menu keeps the bongocat" 'bongocat.gif' "$QS/Session.qml"
check_grep "popouts slide into place" 'y: (1 - root.prog)' "$QS/Popouts.qml"
check "popouts do not scale when opening" "! grep -q 'scale: 0.95' '$QS/Popouts.qml'"
check_grep "popouts fade in while sliding" 'opacity: Math.min(1, Math.max(0, root.prog' "$QS/Popouts.qml"
check_grep "popout size snaps on open" 'enabled: root.sizing' "$QS/Popouts.qml"
check_grep "popouts keep input on the card" 'mask: Region { item: frame }' "$QS/Popouts.qml"
check_grep "popouts include the clipboard panel" 'PopoutClipboard {' "$QS/Popouts.qml"
check_grep "clipboard panel is wider" 'kind === "clipboard" ? 360' "$QS/Popouts.qml"
check_grep "clipboard takes the keyboard while open" 'WlrKeyboardFocus.Exclusive' "$QS/Popouts.qml"
check_grep "clipboard copies with cliphist" 'cliphist decode' "$QS/PopoutClipboard.qml"
check_grep "clipboard deletes the picked entry" 'cliphist delete' "$QS/PopoutClipboard.qml"
check_grep "clipboard search feeds the filter" 'root.query = text' "$QS/PopoutClipboard.qml"
check_grep "clipboard list fits whole rows" 'Math.min(308' "$QS/PopoutClipboard.qml"
check_grep "run.sh keeps a clipboard watcher" 'wl-paste --watch cliphist store' "$QS/run.sh"
check_grep "clipboard packages are required" 'cliphist wl-clipboard' "$SRC/scripts/deps.sh"
check_grep "clipboard rows show a thumbnail" 'PreserveAspectCrop' "$QS/PopoutClipboard.qml"
check_grep "clipboard generates thumbnails" 'clip-thumbs.sh' "$QS/PopoutClipboard.qml"
check_grep "thumbnails go to the shell cache" 'selene/clip' "$QS/scripts/clip-thumbs.sh"
check_grep "bar has a clipboard icon" 'ClipboardIcon {' "$QS/Bar.qml"
check_grep "clipboard icon follows the history" 'visible: count > 0' "$QS/ClipboardIcon.qml"
check "clock no longer shows a date icon" "! grep -q 'iconCalendar' '$QS/Clock.qml'"
check_grep "nexus tracks the requested theme mode" 'root.themeMode' "$QS/Nexus.qml"
check_grep "palette resolves auto by luminance" '0.58' "$QS/scripts/palette.py"
check_grep "lock screen has a state message" 'id: stateMessage' "$QS/LockSurface.qml"
check_grep "lock media card uses the album art" 'id: mediaCard' "$QS/LockSurface.qml"
check "lock screen has no lyrics card" "! grep -q 'LyricList' '$QS/LockSurface.qml'"
check "lock screen has no calendar" "! grep -q 'CalendarCard' '$QS/LockSurface.qml'"
check "lock screen has no notification card" "! grep -q 'recentNotifs' '$QS/LockSurface.qml'"
check "lock screen has no resource readouts" "! grep -q 'ResBar' '$QS/LockSurface.qml'"
check "lock screen has no system status row" "! grep -q 'headerSpacer' '$QS/LockSurface.qml'"
check_grep "lock clock is a single line" 'Qt.formatTime(root.now, "HH:mm")' "$QS/LockSurface.qml"
check_grep "lock media card has transport controls" 'component TransportButton' "$QS/LockSurface.qml"
check_grep "lock transport buttons are round" 'radius: width / 2' "$QS/LockSurface.qml"
check_grep "tray menu uses QsMenuAnchor" 'QsMenuAnchor' "$QS/Tray.qml"
check "tray does not use the removed menu api" "! grep -q 'menu.open()' '$QS/Tray.qml'"
check_grep "launcher rescans when it opens" 'refresh();' "$QS/Launcher.qml"
check "quickshell tarball installer is installed" "[ -x '$QS/scripts/install-quickshell.sh' ]"
check_grep "shell registers a polkit agent" 'PolkitAgent' "$QS/PolkitPrompt.qml"
check_grep "nexus has a region page" 'RegionPage {' "$QS/Nexus.qml"
check_grep "region page changes the time zone" 'set-timezone.sh' "$QS/RegionPage.qml"
check_grep "keyboard settings live in the niri page" 'root.setKbLayout' "$QS/Nexus.qml"
check_grep "nexus has a display page" 'DisplayPage {' "$QS/Nexus.qml"
check_grep "display page is in the sidebar" 'label: \"Display\"' "$QS/Nexus.qml"
check_grep "display page previews every monitor" 'monitorRow' "$QS/DisplayPage.qml"
check_grep "nexus is wider than before" 'Math.min(900' "$QS/Nexus.qml"
check_grep "display page sets the output mode" '--output-mode' "$QS/DisplayPage.qml"
check_grep "display page sets scale and rotation" '--output-transform' "$QS/DisplayPage.qml"
check_grep "niri-config writes output blocks" 'def set_output' "$QS/scripts/niri-config.py"
check_grep "closed dashboard stops its animation" 'live: root.active' "$QS/DashPage.qml"
check "system page is gone" "[ ! -e '$QS/SystemPage.qml' ]"
check_grep "bar paints the frame band" 'theme.shellSurface' "$QS/Bar.qml"
check_grep "bar and frame share one surface" 'namespace: "selene-surface"' "$QS/Bar.qml"
check_grep "the surface only takes input on the band" 'mask: Region' "$QS/Bar.qml"
check_grep "frame rounds the inner corners" 'notchSource' "$QS/Bar.qml"
check "frame is not a separate window any more" "[ ! -e '$QS/Frame.qml' ]"
check_grep "exclusions reserve the bar band" 'zone: root.theme ? root.theme.barBand' "$QS/Exclusions.qml"
check_grep "tarball installer fetches the release" 'archive/refs/tags' "$QS/scripts/install-quickshell.sh"
check_grep "tarball installer installs with pacman" 'pacman -U' "$QS/scripts/install-quickshell.sh"

apps=$(env -i PATH="$PATH" HOME="$HOME_DIR" XDG_DATA_HOME="$DATA" \
    XDG_DATA_DIRS="/usr/local/share:/usr/share" \
    python3 "$QS/scripts/list-apps.py" | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))')
check "launcher finds applications" "[ '$apps' -gt 0 ]"

env -i PATH="$PATH" HOME="$HOME_DIR" XDG_CONFIG_HOME="$CONFIG" XDG_STATE_HOME="$STATE" \
    XDG_DATA_HOME="$DATA" XDG_CACHE_HOME="$CACHE" \
    sh "$SRC/scripts/fish.sh" >/dev/null 2>&1 || fail "fish.sh exited non-zero"

if [ "$FAIL" -eq 0 ]; then
    printf '\nall checks passed\n'
    exit 0
fi

printf '\n%s check(s) failed\n' "$FAIL"
exit 1
