import QtQuick

Item {
    id: root
    property var theme
    property bool checked: false
    signal toggled(bool value)

    implicitWidth: 42
    implicitHeight: 24

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked
             ? (root.theme ? root.theme.primary : "#ffffff")
             : (root.theme ? root.theme.surfaceContainerHighest : "#444444")
        Behavior on color {
            ColorAnimation {
                duration: root.theme ? root.theme.durDefault : 200
                easing.bezierCurve: root.theme ? root.theme.easingEffects : [0.34, 0.8, 0.34, 1]
            }
        }
    }

    Rectangle {
        width: 16
        height: 16
        radius: 8
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? track.width - width - 4 : 4
        color: root.checked
             ? (root.theme ? root.theme.m3onPrimary : "#000000")
             : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
        Behavior on x {
            NumberAnimation {
                duration: root.theme ? root.theme.durDefault : 200
                easing.bezierCurve: root.theme ? root.theme.easingSpatialFast : [0.42, 1.67, 0.21, 0.9, 1, 1]
            }
        }
        Behavior on color { ColorAnimation { duration: 200 } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.checked = !root.checked;
            root.toggled(root.checked);
        }
    }
}
