import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: root
    property var theme
    property var targetScreen

    component Edge: PanelWindow {
        property int zone: root.theme ? root.theme.frameReserve : 20

        color: "transparent"
        screen: root.targetScreen
        implicitWidth: 1
        implicitHeight: 1
        exclusiveZone: zone
        mask: Region {}

        WlrLayershell.namespace: "selene-exclusion"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    }

    Edge {
        anchors.top: true
        zone: root.theme ? root.theme.frameBorder : 10
    }

    Edge {
        anchors.right: true
        zone: root.theme ? root.theme.frameBorder : 10
    }

    Edge {
        anchors.bottom: true
        zone: root.theme ? root.theme.frameBorder : 10
    }

    Edge {
        anchors.left: true
        zone: root.theme ? root.theme.barBand : 60
    }
}
