import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

Column {
    id: root
    property var theme
    spacing: 2

    Repeater {
        model: SystemTray.items

        delegate: Item {
            id: slot
            required property var modelData

            width: root.theme ? root.theme.barInner : 40
            height: 28

            QsMenuAnchor {
                id: trayMenu
                menu: slot.modelData ? slot.modelData.menu : null
                anchor.item: hov
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom
            }

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: root.theme ? root.theme.m3onSurface : "#ffffff"
                opacity: hov.containsMouse ? (root.theme ? root.theme.hoverOpacity : 0.08) : 0
                Behavior on opacity { NumberAnimation { duration: 200; easing.bezierCurve: [0.34, 0.8, 0.34, 1.0] } }
            }

            Image {
                anchors.centerIn: parent
                width: 24
                height: 24
                sourceSize.width: 48
                sourceSize.height: 48
                source: slot.modelData ? Quickshell.iconPath(slot.modelData.icon, true) : ""
                visible: status === Image.Ready
                smooth: true
            }

            MouseArea {
                id: hov
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (slot.modelData && slot.modelData.hasMenu && slot.modelData.menu)
                        trayMenu.open();
                }
            }
        }
    }
}
