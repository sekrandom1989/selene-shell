import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property var map: ({})

    function iconFor(appId) {
        const fallback = Quickshell.iconPath("application-x-executable", true);
        if (!appId)
            return fallback;
        const key = ("" + appId).toLowerCase();
        const name = root.map[key] || appId;
        const path = Quickshell.iconPath(name, true);
        return path.length > 0 ? path : fallback;
    }

    Process {
        id: scan
        command: ["sh", "-c",
            "for d in \"${XDG_DATA_HOME:-$HOME/.local/share}/applications\" " +
            "$(printf '%s' \"${XDG_DATA_DIRS:-/usr/local/share:/usr/share}\" | tr ':' ' '); do " +
            "for f in \"$d\"/*.desktop; do " +
            "[ -f \"$f\" ] || continue; " +
            "i=$(grep -m1 '^Icon=' \"$f\" 2>/dev/null) || continue; " +
            "[ -n \"$i\" ] || continue; " +
            "echo \"$(basename \"$f\" .desktop)|${i#Icon=}\"; " +
            "done; done"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                const lines = text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i];
                    const p = line.indexOf("|");
                    if (p <= 0)
                        continue;
                    const id = line.substring(0, p).toLowerCase();
                    const icon = line.substring(p + 1).trim();
                    if (icon && !out[id])
                        out[id] = icon;
                }
                root.map = out;
            }
        }
    }
}
