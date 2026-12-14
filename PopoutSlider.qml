import QtQuick

Item {
    id: root
    property var theme
    property real value: 0
    property color trackColor: theme ? theme.surfaceContainerHighest : "#333333"
    property color fillColor: theme ? theme.primary : "#ffffff"
    property int knobSize: 16
    signal moved(real v)

    implicitHeight: 26
    implicitWidth: 200

    readonly property real usable: Math.max(1, width - knobSize)

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: root.trackColor
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: root.knobSize / 2 + root.usable * Math.max(0, Math.min(1, root.value))
        height: 6
        radius: 3
        color: root.fillColor
    }

    Rectangle {
        x: root.usable * Math.max(0, Math.min(1, root.value))
        anchors.verticalCenter: parent.verticalCenter
        width: root.knobSize
        height: root.knobSize
        radius: root.knobSize / 2
        color: root.fillColor
        Behavior on x {
            enabled: !mouse.pressed
            NumberAnimation {
                duration: root.theme ? root.theme.durFast : 150
                easing.bezierCurve: root.theme ? root.theme.easingEffects : [0.34, 0.8, 0.34, 1]
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.topMargin: -4
        anchors.bottomMargin: -4
        preventStealing: true

        function setFromX(x) {
            const v = Math.max(0, Math.min(1, (x - root.knobSize / 2) / root.usable));
            root.moved(v);
        }

        onPressed: mouse => setFromX(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                setFromX(mouse.x);
        }
        onWheel: wheel => {
            root.moved(Math.max(0, Math.min(1, root.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))));
            wheel.accepted = true;
        }
    }
}
