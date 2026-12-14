import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property bool active: false
    readonly property int barCount: 32
    property var values: []

    function blank() {
        const out = [];
        for (let i = 0; i < root.barCount; i++)
            out.push(0);
        return out;
    }

    function sample(text) {
        const parts = text.split(";");
        const prev = root.values;
        const out = [];
        for (let i = 0; i < root.barCount; i++) {
            const raw = parseInt(parts[i] || "0", 10);
            const v = isNaN(raw) ? 0 : Math.pow(Math.min(1, raw / 100), 0.45);
            const p = prev.length > i ? prev[i] : 0;
            out.push(Math.max(0, Math.min(1, p * 0.4 + v * 0.6)));
        }
        root.values = out;
    }

    Component.onCompleted: values = blank()

    onActiveChanged: if (!active) values = blank()

    Process {
        id: proc

        command: ["cava", "-p", Quickshell.shellPath("assets/cava.conf")]
        running: root.active
        stdout: SplitParser {
            onRead: data => root.sample(data)
        }
    }
}
