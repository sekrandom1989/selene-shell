import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    property var theme
    signal hovered(bool hovered)

    color: "transparent"
    WlrLayershell.namespace: "selene-edge"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        right: true
    }
    margins {
        top: 40
        bottom: 40
        right: 0
    }

    implicitWidth: 10

    HoverHandler {
        id: edge
        onHoveredChanged: root.hovered(hovered)
    }
}
