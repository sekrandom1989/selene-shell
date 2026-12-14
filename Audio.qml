import QtQuick
import Quickshell
import Quickshell.Io

BarIcon {
    id: root
    property int volume: 0
    property bool muted: false

    glyph: muted || volume === 0 ? theme.iconVolumeMute
         : volume < 40 ? theme.iconVolumeLow
         : theme.iconVolumeHigh
    glyphSize: 20
    glyphColor: root.theme ? root.theme.secondary : "#cccccc"
    moduleHeight: 26
    active: muted

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: volumeProc.running = true
    }

    Component.onCompleted: volumeProc.running = true

    Process {
        id: volumeProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/Volume:\s*([\d.]+)/);
                if (m) root.volume = Math.round(parseFloat(m[1]) * 100);
                root.muted = text.indexOf("MUTED") !== -1;
            }
        }
    }

    onScrolled: direction => {
        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", direction > 0 ? "5%+" : "5%-"]);
        refresh.start();
    }

    Timer {
        id: refresh
        interval: 120
        onTriggered: volumeProc.running = true
    }
}
