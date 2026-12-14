import QtQuick

MouseArea {
    id: root

    property color color: "#ffffff"
    property real radius: height / 2
    property bool disabled: false
    property bool showHover: true
    property real hoverOpacity: 0.08
    property real rippleOpacity: 0.14

    hoverEnabled: true
    enabled: !disabled
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.color
        opacity: root.showHover && root.containsMouse && !root.disabled ? root.hoverOpacity : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.bezierCurve: [0.34, 0.8, 0.34, 1.0, 1, 1]
            }
        }
        Behavior on radius {
            NumberAnimation {
                duration: 200
                easing.bezierCurve: [0.34, 0.8, 0.34, 1.0, 1, 1]
            }
        }
    }

    Rectangle {
        id: ripple

        width: 12
        height: 12
        radius: width / 2
        color: root.color
        opacity: 0
        visible: opacity > 0

        readonly property real maxScale: (Math.hypot(root.width, root.height) + 24) / 12
    }

    onPressed: mouse => {
        ripple.x = mouse.x - ripple.width / 2;
        ripple.y = mouse.y - ripple.height / 2;
        ripple.scale = 0;
        ripple.opacity = root.rippleOpacity;
        rippleAnim.restart();
    }

    ParallelAnimation {
        id: rippleAnim

        NumberAnimation {
            target: ripple
            property: "scale"
            from: 0
            to: ripple.maxScale
            duration: 450
            easing.bezierCurve: [0.0, 0.0, 0.0, 1.0, 1, 1]
        }
        SequentialAnimation {
            PauseAnimation { duration: 40 }
            NumberAnimation {
                target: ripple
                property: "opacity"
                to: 0
                duration: 420
                easing.bezierCurve: [0.34, 0.8, 0.34, 1.0, 1, 1]
            }
        }
    }
}
