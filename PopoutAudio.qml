import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: root
    property var theme
    signal closeRequested()

    spacing: 8
    width: 320
    property int volume: 0
    property bool muted: false
    property bool sourceMuted: false
    property var sinks: []
    property var sources: []

    readonly property string volIcon: muted || volume === 0
        ? (theme ? theme.iconVolumeMute : "")
        : volume < 40 ? (theme ? theme.iconVolumeLow : "") : (theme ? theme.iconVolumeHigh : "")

    function refresh() {
        if (!volProc.running)
            volProc.running = true;
        if (!srcProc.running)
            srcProc.running = true;
        if (!devProc.running)
            devProc.running = true;
    }

    function setVolume(v) {
        const pct = Math.round(Math.max(0, Math.min(1, v)) * 100);
        root.volume = pct;
        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", pct + "%"]);
        volTimer.restart();
    }

    function toggleMute() {
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
        volTimer.restart();
    }

Item { implicitWidth: 320; implicitHeight: 0 }

    Item {
        width: parent.width
        height: 32

        Text {
            anchors.left: parent.left
            anchors.right: muteBtn.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: "Volume" + (root.muted ? " (muted)" : " (" + root.volume + "%)")
            color: root.theme ? root.theme.m3onSurface : "#ffffff"
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: root.theme ? root.theme.textBodyMedium : 19
            font.weight: Font.Medium
        }

        Rectangle {
            id: muteBtn
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 32
            height: 32
            radius: 16
            color: root.muted
                 ? (root.theme ? root.theme.primary : "#ffffff")
                 : (root.theme ? root.theme.surfaceContainerHighest : "#3a3836")

            Text {
                anchors.centerIn: parent
                text: root.volIcon
                color: root.muted
                     ? (root.theme ? root.theme.m3onPrimary : "#000000")
                     : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                font.family: root.theme ? root.theme.iconFamily : "monospace"
                font.pixelSize: 18
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleMute()
            }
        }
    }

    PopoutSlider {
        width: parent.width
        theme: root.theme
        value: root.volume / 100
        onMoved: v => root.setVolume(v)
    }

    Rectangle {
        width: parent.width
        height: 1
        color: root.theme ? Qt.rgba(root.theme.outline.r, root.theme.outline.g, root.theme.outline.b, 0.2) : "#333333"
    }

    Text {
        text: "Output device"
        color: root.theme ? root.theme.m3onSurface : "#ffffff"
        font.family: root.theme ? root.theme.fontFamily : "sans"
        font.pixelSize: root.theme ? root.theme.textBody : 16
        font.weight: Font.Medium
        topPadding: 4
    }

    Column {
        width: parent.width
        spacing: 2

        Repeater {
            model: root.sinks

            Rectangle {
                id: sinkRow
                required property var modelData
                width: root.width
                height: 32
                radius: root.theme ? root.theme.roundingM : 12
                color: "transparent"

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: root.theme ? root.theme.m3onSurface : "#ffffff"
                    opacity: sinkHover.containsMouse ? (root.theme ? root.theme.hoverOpacity : 0.08) : 0
                }

                Rectangle {
                    id: dot
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    radius: 4
                    color: sinkRow.modelData.active
                         ? (root.theme ? root.theme.primary : "#ffffff")
                         : "transparent"
                    border.width: 1.4
                    border.color: root.theme ? root.theme.outline : "#888888"
                }

                Text {
                    anchors.left: dot.right
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: sinkRow.modelData.name
                    elide: Text.ElideRight
                    color: sinkRow.modelData.active
                         ? (root.theme ? root.theme.primary : "#ffffff")
                         : (root.theme ? root.theme.m3onSurface : "#ffffff")
                    font.family: root.theme ? root.theme.fontFamily : "sans"
                    font.pixelSize: root.theme ? root.theme.textBody : 16
                    font.weight: sinkRow.modelData.active ? Font.Medium : Font.Normal
                }

                MouseArea {
                    id: sinkHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Quickshell.execDetached(["wpctl", "set-default", "" + sinkRow.modelData.id]);
                        debounce.restart();
                    }
                }
            }
        }
    }

    Text {
        text: "Input device"
        color: root.theme ? root.theme.m3onSurface : "#ffffff"
        font.family: root.theme ? root.theme.fontFamily : "sans"
        font.pixelSize: root.theme ? root.theme.textBody : 16
        font.weight: Font.Medium
        topPadding: 4
    }

    Column {
        width: parent.width
        spacing: 2

        Repeater {
            model: root.sources

            Rectangle {
                id: srcRow
                required property var modelData
                width: root.width
                height: 32
                radius: root.theme ? root.theme.roundingM : 12
                color: "transparent"

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: root.theme ? root.theme.m3onSurface : "#ffffff"
                    opacity: srcHover.containsMouse ? (root.theme ? root.theme.hoverOpacity : 0.08) : 0
                }

                Rectangle {
                    id: srcDot
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    radius: 4
                    color: srcRow.modelData.active
                         ? (root.theme ? root.theme.primary : "#ffffff")
                         : "transparent"
                    border.width: 1.4
                    border.color: root.theme ? root.theme.outline : "#888888"
                }

                Text {
                    anchors.left: srcDot.right
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: srcRow.modelData.name
                    elide: Text.ElideRight
                    color: srcRow.modelData.active
                         ? (root.theme ? root.theme.primary : "#ffffff")
                         : (root.theme ? root.theme.m3onSurface : "#ffffff")
                    font.family: root.theme ? root.theme.fontFamily : "sans"
                    font.pixelSize: root.theme ? root.theme.textBody : 16
                }

                MouseArea {
                    id: srcHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Quickshell.execDetached(["wpctl", "set-default", "" + srcRow.modelData.id]);
                        debounce.restart();
                    }
                }
            }
        }
    }

    Rectangle {
        width: parent.width
        height: 32
        radius: 16
        color: root.sourceMuted
             ? (root.theme ? root.theme.errorContainer : "#ffdddd")
             : (root.theme ? root.theme.surfaceContainerHigh : "#2a2826")

        Text {
            anchors.centerIn: parent
            text: root.sourceMuted ? "Unmute microphone" : "Mute microphone"
            color: root.sourceMuted
                 ? (root.theme ? root.theme.m3onErrorContainer : "#000000")
                 : (root.theme ? root.theme.m3onSurface : "#ffffff")
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: root.theme ? root.theme.textBody : 16
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]);
                debounce.restart();
            }
        }
    }

    Timer {
        interval: 800
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

    Timer {
        id: volTimer
        interval: 120
        onTriggered: root.refresh()
    }

    Timer {
        id: debounce
        interval: 350
        onTriggered: root.refresh()
    }

    function parseDevices(text, section) {
        const out = [];
        let inSection = false;
        let seen = false;
        for (const line of text.split("\n")) {
            if (line.indexOf("Sinks:") !== -1 || line.indexOf("Sources:") !== -1) {
                const wanted = section === "sink" ? line.indexOf("Sinks:") !== -1
                                                   : line.indexOf("Sources:") !== -1;
                if (wanted && !seen) {
                    inSection = true;
                    seen = true;
                } else {
                    inSection = false;
                }
                continue;
            }
            if (!inSection)
                continue;
            if (/[├└]─\s/.test(line)) {
                inSection = false;
                continue;
            }
            const m = line.match(/(\*)?\s*(\d+)\.\s+(.*?)(\s*\[vol:.*)?$/);
            if (!m)
                continue;
            out.push({
                id: parseInt(m[2]),
                active: m[1] === "*",
                name: (m[3] || "").trim()
            });
        }
        return out;
    }

    Process {
        id: devProc
        command: ["wpctl", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.sinks = root.parseDevices(text, "sink");
                root.sources = root.parseDevices(text, "source");
            }
        }
    }

    Process {
        id: volProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/Volume:\s*([\d.]+)/);
                if (m)
                    root.volume = Math.round(parseFloat(m[1]) * 100);
                root.muted = text.indexOf("MUTED") !== -1;
            }
        }
    }

    Process {
        id: srcProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]
        stdout: StdioCollector {
            onStreamFinished: root.sourceMuted = text.indexOf("MUTED") !== -1
        }
    }

    Component.onCompleted: root.refresh()

    onVisibleChanged: if (visible)
        root.refresh()
}
