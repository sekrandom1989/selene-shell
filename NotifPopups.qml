import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    property var theme
    property var notifications
    property var appIcons
    property int expireMs: 6000
    property var popups: notifications ? notifications.popups : []

    readonly property int notifWidth: 430
    readonly property int pad: 16

    visible: popups.length > 0
    color: "transparent"

    WlrLayershell.namespace: "selene-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        right: true
    }
    margins {
        top: 14
        right: 14
    }

    implicitWidth: notifWidth
    implicitHeight: Math.min((screen ? screen.height : 768) - 28, column.implicitHeight)

    Column {
        id: column
        width: parent.width
        spacing: 8
        clip: true

        Repeater {
            model: root.popups

            Item {
                id: wrap
                required property var modelData
                width: column.width
                height: card.implicitHeight

                opacity: 0
                x: 60

                NotifCard {
                    id: card
                    width: wrap.width
                    theme: root.theme
                    appIcons: root.appIcons
                    expireMs: root.expireMs
                    notification: wrap.modelData
                    onDismissed: root.notifications.remove(wrap.modelData)
                    onExpired: root.notifications.remove(wrap.modelData)
                }

                Component.onCompleted: {
                    opacity = 1;
                    x = 0;
                }
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.theme ? root.theme.durDefault : 200
                        easing.bezierCurve: root.theme ? root.theme.easingEffects : [0.34, 0.8, 0.34, 1]
                    }
                }
                Behavior on x {
                    NumberAnimation {
                        duration: root.theme ? root.theme.durSpatialFast : 350
                        easing.bezierCurve: root.theme ? root.theme.easingSpatialFast : [0.42, 1.67, 0.21, 0.9, 1, 1]
                    }
                }
            }
        }
    }
}
