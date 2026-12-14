import QtQuick
import QtQuick.Effects

Item {
    id: root

    property var theme
    property var media
    property var cava

    property int coverSize: 200
    property int coverRadius: 100
    property real gap: 12
    property real barWidth: 3
    property color barColor: theme ? theme.primary : "#e5a887"
    property color barTrack: theme ? theme.surfaceContainerHigh : "#302c28"

    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real maxMagnitude: Math.max(6, (Math.min(width, height) - coverSize) / 2 - gap)
    readonly property var values: cava ? cava.values : []

    function edgeDistance(angle) {
        const a = root.coverSize / 2;
        const r = root.coverRadius;
        const c = Math.abs(Math.cos(angle));
        const s = Math.abs(Math.sin(angle));
        return (a - r) / Math.max(c, s) + r;
    }

    Repeater {
        model: root.cava ? root.cava.barCount : 32

        delegate: Rectangle {
            required property int index

            readonly property real angle: index * 2 * Math.PI / (root.cava ? root.cava.barCount : 32)
            readonly property real value: root.values.length > index
                ? Math.max(0, Math.min(1, root.values[index])) : 0
            readonly property real base: root.edgeDistance(angle) + root.gap / 2
            readonly property real len: 3 + value * root.maxMagnitude

            width: root.barWidth
            height: len
            radius: width / 2
            color: root.barColor
            opacity: 0.35 + 0.65 * value
            x: root.cx + (base + len / 2) * Math.cos(angle) - width / 2
            y: root.cy + (base + len / 2) * Math.sin(angle) - height / 2
            antialiasing: true

            transform: Rotation {
                origin.x: width / 2
                origin.y: height / 2
                angle: index * 360 / (root.cava ? root.cava.barCount : 32) + 90
            }
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: root.coverSize
        height: width
        radius: root.coverRadius
        color: root.theme ? root.theme.surfaceContainerHigh : "#302c28"

        Image {
            id: art

            anchors.fill: parent
            source: root.media ? root.media.artUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
            sourceSize.width: width
            sourceSize.height: height
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: artMask
            }
        }

        Rectangle {
            id: artMask

            anchors.fill: parent
            radius: root.coverRadius
            color: "white"
            visible: false
            layer.enabled: true
        }

        Text {
            anchors.centerIn: parent
            visible: art.status !== Image.Ready
            text: root.theme ? root.theme.iconMusicNote : ""
            font.family: root.theme ? root.theme.iconFamily : "monospace"
            font.pixelSize: 56
            renderType: Text.NativeRendering
            color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
            opacity: 0.5
        }
    }
}
