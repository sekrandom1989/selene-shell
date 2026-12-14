import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root
    property var theme

    property real volume: 0
    property bool muted: false
    property real sourceVolume: 0
    property bool sourceMuted: false
    property int lastVolumePct: -1
    property int lastSourcePct: -1

    property bool enableBrightness: true
    property bool enableMicrophone: false

    property real brightness: 1
    property int brightnessPercent: 100
    property int lastBrightness: -1

    property bool active: false
    property bool hovered: false
    property real offsetScale: active ? 0 : 1

    readonly property int sliderWidth: 30
    readonly property int sliderHeight: 150
    readonly property int pad: 16
    readonly property int gap: 12

    visible: offsetScale < 1
    color: "transparent"

    WlrLayershell.namespace: "selene-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        right: true
        top: true
    }
    margins {
        right: (theme ? theme.borderThickness : 10) + Math.round((-implicitWidth - 5) * offsetScale)
        top: Math.round(((screen ? screen.height : 768) - implicitHeight) / 2)
    }

    implicitWidth: column.implicitWidth + pad * 2
    implicitHeight: column.implicitHeight + pad * 2

    Behavior on offsetScale {
        NumberAnimation {
            duration: theme ? theme.durSpatial : 500
            easing.bezierCurve: theme ? theme.easingSpatial : [0.38, 1.21, 0.22, 1, 1, 1]
        }
    }

    function show() {
        if (root.active) {
            hideTimer.restart();
            return;
        }
        root.active = true;
        hideTimer.restart();
    }

    Timer {
        id: hideTimer
        interval: 2000
        onTriggered: if (!root.hovered)
            root.active = false
    }

    Timer {
        interval: 400
        repeat: true
        running: true
        onTriggered: audioProc.running = true
    }

    Process {
        id: audioProc
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@; wpctl get-volume @DEFAULT_AUDIO_SOURCE@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length < 2)
                    return;

                function parse(line) {
                    const m = line.match(/Volume:\s*([\d.]+)/);
                    return {
                        v: m ? Math.round(parseFloat(m[1]) * 100) : 0,
                        m: line.indexOf("MUTED") !== -1
                    };
                }

                const s = parse(lines[0]);
                const src = parse(lines[1]);

                if (root.lastVolumePct >= 0 && (s.v !== root.lastVolumePct || s.m !== root.muted))
                    root.show();
                if (root.lastSourcePct >= 0 && (src.v !== root.lastSourcePct || src.m !== root.sourceMuted))
                    root.show();

                root.lastVolumePct = s.v;
                root.lastSourcePct = src.v;
                root.volume = s.v / 100;
                root.muted = s.m;
                root.sourceVolume = src.v / 100;
                root.sourceMuted = src.m;
            }
        }
    }

    Timer {
        interval: 500
        repeat: true
        running: root.enableBrightness
        onTriggered: brightProc.running = true
    }

    Process {
        id: brightProc
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseInt(text.trim());
                if (isNaN(v))
                    return;
                if (root.lastBrightness >= 0 && v !== root.lastBrightness)
                    root.show();
                root.lastBrightness = v;
                root.brightnessPercent = v;
                root.brightness = v / 100;
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.theme ? root.theme.roundingXL : 28
        color: root.theme ? root.theme.surfaceContainerHigh : "#222020"
        opacity: 1 - root.offsetScale
        Behavior on opacity {
            NumberAnimation {
                duration: root.theme ? root.theme.durDefault : 200
                easing.bezierCurve: root.theme ? root.theme.easingEffects : [0.34, 0.8, 0.34, 1]
            }
        }

        Column {
            id: column
            anchors.centerIn: parent
            spacing: root.gap

            FilledSlider {
                theme: root.theme
                width: root.sliderWidth
                height: root.sliderHeight
                icon: root.muted || root.volume === 0
                    ? (root.theme ? root.theme.iconVolumeMute : "")
                    : root.volume < 0.4
                      ? (root.theme ? root.theme.iconVolumeLow : "")
                      : (root.theme ? root.theme.iconVolumeHigh : "")
                value: root.volume
                onMoved: v => {
                    Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", Math.round(v * 100) + "%"]);
                }
                onWheel: dy => {
                    Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", dy > 0 ? "5%+" : "5%-"]);
                }
            }

            FilledSlider {
                visible: root.enableMicrophone
                theme: root.theme
                width: root.sliderWidth
                height: root.enableMicrophone ? root.sliderHeight : 0
                icon: root.theme ? (root.sourceMuted ? root.theme.iconMicOff : root.theme.iconMic) : ""
                value: root.sourceVolume
                onMoved: v => {
                    Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", Math.round(v * 100) + "%"]);
                }
                onWheel: dy => {
                    Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", dy > 0 ? "5%+" : "5%-"]);
                }
            }

            FilledSlider {
                visible: root.enableBrightness
                theme: root.theme
                width: root.sliderWidth
                height: root.enableBrightness ? root.sliderHeight : 0
                icon: root.theme ? root.theme.iconSun : ""
                value: root.brightness
                onMoved: v => {
                    const pct = Math.round(v * 100);
                    root.brightness = pct / 100;
                    Quickshell.execDetached(["brightnessctl", "set", pct + "%"]);
                }
                onWheel: dy => {
                    Quickshell.execDetached(["brightnessctl", "set", dy > 0 ? "5%+" : "5%-"]);
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onEntered: {
                root.hovered = true;
                hideTimer.stop();
            }
            onExited: {
                root.hovered = false;
                hideTimer.restart();
            }
        }
    }
}
