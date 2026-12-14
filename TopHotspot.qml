import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    property var theme
    signal hovered(bool hovered)

    color: "transparent"
    WlrLayershell.namespace: "selene-dashboard-edge"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        left: true
        right: true
    }
    margins {
        left: theme ? theme.barBand : 60
    }

    implicitHeight: theme ? theme.frameBorder : 10

    HoverHandler {
        id: edge
        onHoveredChanged: root.hovered(hovered)
    }
}
