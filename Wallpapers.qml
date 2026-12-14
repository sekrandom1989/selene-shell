import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property var settings
    property string dir: settings && settings.wallpaperDir.length > 0
                         ? settings.wallpaperDir
                         : Quickshell.env("HOME") + "/Pictures"
    property var items: []
    property string current: ""
    property bool ready: false
    property bool applying: false
    property string lastApplied: ""

    readonly property string scriptDir: Quickshell.shellPath("scripts")

    function refresh() {
        if (!scan.running)
            scan.running = true;
        if (!currentProc.running)
            currentProc.running = true;
    }

    function setWallpaper(path) {
        root.current = path;
        root.applying = true;
        root.lastApplied = path;
        applyProc.command = ["sh", root.scriptDir + "/set-wallpaper.sh", path, "--no-scheme"];
        schemeProc.command = ["sh", root.scriptDir + "/scheme.sh", path];
        applyProc.running = true;
    }

    function indexOfCurrent() {
        for (let i = 0; i < root.items.length; i++) {
            if (root.items[i].path === root.current)
                return i;
        }
        return -1;
    }

    function parse(text) {
        const out = [];
        const lines = text.split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            if (!line)
                continue;
            const p = line.split("|");
            if (p.length < 4)
                continue;
            out.push({
                video: p[0] === "vid",
                path: p[1],
                thumb: p[2],
                name: p[3]
            });
        }
        root.items = out;
        root.ready = true;
    }

    Process {
        id: scan
        command: ["sh", root.scriptDir + "/list-wallpapers.sh", root.dir]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    Process {
        id: currentProc
        command: ["sh", "-c",
            "p=$(cat \"${XDG_STATE_HOME:-$HOME/.local/state}/selene/wallpaper\" 2>/dev/null); " +
            "[ -n \"$p\" ] || p=$(cat \"${XDG_CACHE_HOME:-$HOME/.cache}/current_wallpaper\" 2>/dev/null); " +
            "printf '%s' \"$p\""]
        stdout: StdioCollector {
            onStreamFinished: root.current = text.trim()
        }
    }

    Process {
        id: applyProc

        onExited: {
            if (root.lastApplied !== "")
                schemeProc.running = true;
            else
                root.applying = false;
        }
    }

    Process {
        id: schemeProc

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    console.log("scheme.sh:", text.trim());
            }
        }
        onExited: {
            root.applying = false;
            root.lastApplied = "";
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: root.refresh()
}
