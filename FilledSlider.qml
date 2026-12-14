import QtQuick

Item {
    id: root
    property var theme
    property string icon: ""
    property real value: 0
    property real from: 0
    property real to: 1
    property bool moving: false
    signal moved(real v)
    signal wheel(int dy)

    implicitWidth: 30
    implicitHeight: 150

    readonly property real handleSize: width
    readonly property real usable: Math.max(1, height - handleSize)
    readonly property real shown: (Math.max(from, Math.min(to, value)) - from) / Math.max(0.0001, to - from)

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.theme ? root.theme.surfaceContainer : "#262320"
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        y: handle.y + handle.height / 2
        height: parent.height - y
        radius: parent.width / 2
        color: root.theme ? root.theme.secondary : "#cccccc"
        visible: height > 0
    }

    Rectangle {
        id: handle
        width: root.handleSize
        height: root.handleSize
        radius: width / 2
        y: (1 - root.shown) * root.usable
        color: root.theme ? root.theme.m3onSurface : "#ffffff"

        Behavior on y {
            enabled: !drag.pressed
            NumberAnimation {
                duration: root.theme ? root.theme.durSpatial : 500
                easing.bezierCurve: root.theme ? root.theme.easingStandard : [0.2, 0, 0, 1, 1, 1]
            }
        }

        Text {
            anchors.centerIn: parent
            text: root.moving ? Math.round(root.shown * 100) : root.icon
            color: root.theme ? root.theme.surface : "#000000"
            font.family: root.moving
                        ? (root.theme ? root.theme.fontFamily : "sans")
                        : (root.theme ? root.theme.iconFamily : "monospace")
            font.pixelSize: root.moving ? 12 : 20
            renderType: Text.NativeRendering
        }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        preventStealing: true

        function setFromY(y) {
            const v = 1 - Math.max(0, Math.min(1, (y - root.handleSize / 2) / root.usable));
            root.moved(root.from + v * (root.to - root.from));
        }

        onPressed: mouse => {
            root.moving = true;
            setFromY(mouse.y);
        }
        onPositionChanged: mouse => {
            if (pressed)
                setFromY(mouse.y);
        }
        onReleased: root.moving = false
        onWheel: wheel => {
            root.wheel(wheel.angleDelta.y);
            wheel.accepted = true;
        }
    }

    Timer {
        interval: 600
        running: root.moving && !drag.pressed
        onTriggered: root.moving = false
    }
}
