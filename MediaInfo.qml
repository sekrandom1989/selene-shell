import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property string title: ""
    property string artist: ""
    property string album: ""
    property bool playing: false
    property bool shuffle: false
    property string loop: "None"
    property real length: 0
    property string artUrl: ""
    property string playerName: ""
    property bool hasPicked: false
    property string pendingPlayer: ""

    property real syncPosition: 0
    property double syncTime: 0
    property double now: Date.now()
    property bool active: true

    readonly property real position: {
        if (!root.playing)
            return root.syncPosition;
        const p = root.syncPosition + Math.max(0, (root.now - root.syncTime) / 1000);
        return root.length > 0 ? Math.min(root.length, p) : p;
    }
    readonly property bool lengthKnown: root.length > 0
    readonly property bool hasMedia: root.title.length > 0 || root.artUrl.length > 0
    readonly property real progress: root.lengthKnown ? Math.max(0, Math.min(1, root.position / root.length)) : 0

    readonly property var metaCommand: {
        const c = ["playerctl"];
        if (root.playerName.length > 0)
            c.push("--player=" + root.playerName);
        c.push("metadata", "--format",
            "{{title}}\n{{artist}}\n{{album}}\n{{status}}\n{{position}}\n{{mpris:length}}\n{{mpris:artUrl}}\n{{shuffle}}\n{{loop}}");
        return c;
    }

    function round(v) {
        return Math.round(v * 100) / 100;
    }

    function command(args) {
        const c = ["playerctl"];
        if (root.playerName.length > 0)
            c.push("--player=" + root.playerName);
        for (let i = 0; i < args.length; i++)
            c.push(args[i]);
        return c;
    }

    function refresh() {
        if (root.hasPicked && root.playerName.length === 0)
            return;
        if (!proc.running)
            proc.running = true;
    }

    function setPlayer(name) {
        root.playerName = name;
        root.hasPicked = true;
        root.clear();
        root.refresh();
    }

    function clear() {
        root.title = "";
        root.artist = "";
        root.album = "";
        root.playing = false;
        root.syncPosition = 0;
        root.syncTime = Date.now();
        root.length = 0;
        root.artUrl = "";
    }

    Process {
        id: picker
        command: ["sh", Quickshell.shellPath("scripts/pick-player.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const name = text.trim();
                if (name === root.playerName)
                    return;
                if (proc.running) {
                    root.pendingPlayer = name;
                    return;
                }
                root.setPlayer(name);
            }
        }
    }

    Process {
        id: proc
        command: root.metaCommand
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n");
                if (!text || l.length < 4) {
                    root.clear();
                    return;
                }
                root.title = (l[0] || "").trim();
                root.artist = (l[1] || "").trim();
                root.album = (l[2] || "").trim();
                root.playing = (l[3] || "").trim() === "Playing";
                root.syncPosition = (parseFloat(l[4] || "0") || 0) / 1000000;
                root.syncTime = Date.now();
                root.length = (parseFloat(l[5] || "0") || 0) / 1000000;
                root.artUrl = (l[6] || "").trim();
                root.shuffle = (l[7] || "").trim() === "true";
                root.loop = (l[8] || "None").trim();
            }
        }
        onExited: {
            if (root.pendingPlayer === "")
                return;
            const name = root.pendingPlayer;
            root.pendingPlayer = "";
            root.setPlayer(name);
        }
    }

    Timer {
        interval: 1000
        running: root.active
        repeat: true
        onTriggered: root.refresh()
    }

    Timer {
        interval: 5000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!picker.running)
                picker.running = true;
        }
    }

    onActiveChanged: if (active)
        refresh()

    Timer {
        interval: 250
        running: root.playing
        repeat: true
        onTriggered: root.now = Date.now()
    }
}
