import QtQuick
import Quickshell.Io

BarIcon {
    id: root
    property int count: 0

    visible: count > 0
    interactive: true
    glyph: theme ? theme.iconClipboard : ""
    glyphSize: 18
    moduleHeight: 26
    glyphColor: theme ? theme.secondary : "#cccccc"

    Timer {
        interval: 4000
        running: true
        repeat: true
        onTriggered: poll.running = true
    }

    Component.onCompleted: poll.running = true

    Process {
        id: poll
        command: ["sh", "-c",
            "cliphist list 2>/dev/null | awk -F'\\t' 'NF > 1 && $1 ~ /^[0-9]+$/ { n++ } END { print n + 0 }'"]
        stdout: StdioCollector {
            onStreamFinished: root.count = parseInt(text.trim()) || 0
        }
    }
}
