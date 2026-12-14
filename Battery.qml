import QtQuick
import Quickshell.Services.UPower

Rectangle {
    id: root
    property var theme
    property var device: UPower.displayDevice

    property int moduleWidth: theme ? theme.barInner : 40
    property int moduleHeight: 26
    property int glyphSize: 20
    property color glyphColor: theme ? theme.secondary : "#cccccc"

    signal clicked()
    signal hoverChanged(bool hovered)

    readonly property bool present: device !== null && device !== undefined && device.ready
    readonly property real rawPercent: present ? device.percentage : 0
    readonly property int percent: Math.round(rawPercent <= 1 ? rawPercent * 100 : rawPercent)
    readonly property bool charging: present && (device.state === UPowerDeviceState.Charging)

    visible: present
    implicitWidth: moduleWidth
    implicitHeight: moduleHeight
    radius: height / 2
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.theme ? root.theme.m3onSurface : "#ffffff"
        opacity: hov.containsMouse ? (root.theme ? root.theme.hoverOpacity : 0.08) : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }

    Item {
        anchors.centerIn: parent
        width: 20
        height: 11

        Rectangle {
            id: body
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 17
            height: 10
            radius: 3
            color: "transparent"
            border.width: 1.2
            border.color: root.charging ? root.theme.primary : root.glyphColor
            Behavior on border.color { ColorAnimation { duration: 200 } }
        }

        Rectangle {
            x: 2.2
            anchors.verticalCenter: parent.verticalCenter
            height: 6.2
            width: Math.max(0, (body.width - 4.4) * root.percent / 100)
            radius: 1.5
            color: root.charging ? root.theme.primary
                 : root.percent <= 15 ? root.theme.error
                 : root.theme.fg
            Behavior on width { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 200 } }
        }

        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 4.5
            radius: 1
            color: root.charging ? root.theme.primary : root.glyphColor
        }
    }

    MouseArea {
        id: hov
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
        onContainsMouseChanged: root.hoverChanged(containsMouse)
    }
}
