import QtQuick
import Quickshell.Wayland

WlSessionLockSurface {
    id: root

    property var lockRoot
    property var pam
    property var theme
    property string wallpaper: ""

    color: "transparent"

    LockSurface {
        anchors.fill: parent
        lockRoot: root.lockRoot
        pam: root.pam
        theme: root.theme
        wallpaper: root.wallpaper
    }
}
