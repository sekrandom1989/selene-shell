import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    property var theme
    property var niri
    property var appIcons
    property var settings
    property real fsProg: 0
    signal launcherRequested()
    signal popoutRequested(string name, real centerY)
    signal popoutHovered(string name, real centerY, bool hovered)
    signal sessionRequested()
    signal sessionHovered(bool hovered)

    readonly property real fs: Math.max(0, Math.min(1, fsProg))
    readonly property real band: Math.round((theme ? theme.barBand : 60) * (1 - fs))
    readonly property real border: Math.round((theme ? theme.frameBorder : 10) * (1 - fs))
    readonly property real corner: Math.max(1, Math.round((theme ? theme.frameRadius : 25) * (1 - fs)))
    readonly property color frameColor: theme ? theme.shellSurface : "#171514"

    readonly property string notchSource: {
        const r = root.corner;
        const svg = '<svg xmlns="http://www.w3.org/2000/svg" width="' + r + '" height="' + r
            + '" viewBox="0 0 ' + r + ' ' + r + '"><path d="M0 0 L' + r + ' 0 A' + r
            + ' ' + r + ' 0 0 0 0 ' + r + ' Z" fill="' + root.frameColor + '"/></svg>';
        return "data:image/svg+xml;utf8," + encodeURIComponent(svg);
    }

    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.namespace: "selene-surface"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region {
        x: 0
        y: 0
        width: Math.max(1, root.band)
        height: root.height
    }

    Rectangle {
        x: 0
        y: 0
        width: root.band
        height: parent.height
        color: root.frameColor
    }

    Rectangle {
        x: 0
        y: 0
        width: parent.width
        height: root.border
        color: root.frameColor
    }

    Rectangle {
        x: 0
        y: parent.height - root.border
        width: parent.width
        height: root.border
        color: root.frameColor
    }

    Rectangle {
        x: parent.width - root.border
        y: 0
        width: root.border
        height: parent.height
        color: root.frameColor
    }

    Image {
        x: root.band
        y: root.border
        width: root.corner
        height: root.corner
        source: root.notchSource
        sourceSize: Qt.size(root.corner, root.corner)
        smooth: true
    }

    Image {
        x: parent.width - root.border - root.corner
        y: root.border
        width: root.corner
        height: root.corner
        rotation: 90
        source: root.notchSource
        sourceSize: Qt.size(root.corner, root.corner)
        smooth: true
    }

    Image {
        x: root.band
        y: parent.height - root.border - root.corner
        width: root.corner
        height: root.corner
        rotation: 270
        source: root.notchSource
        sourceSize: Qt.size(root.corner, root.corner)
        smooth: true
    }

    Image {
        x: parent.width - root.border - root.corner
        y: parent.height - root.border - root.corner
        width: root.corner
        height: root.corner
        rotation: 180
        source: root.notchSource
        sourceSize: Qt.size(root.corner, root.corner)
        smooth: true
    }

    Item {
        x: 0
        y: 0
        width: root.band
        height: parent.height
        clip: true

        ColumnLayout {
            anchors.fill: parent
            opacity: 1 - root.fs
            anchors.topMargin: root.theme ? root.theme.barVPadding : 16
            anchors.bottomMargin: root.theme ? root.theme.barVPadding : 16
            anchors.leftMargin: root.theme ? root.theme.barPadding : 10
            anchors.rightMargin: root.theme ? root.theme.barPadding : 10
            spacing: root.theme ? root.theme.barSpacing : 12

            BarIcon {
                id: logo
                theme: root.theme
                glyph: root.theme ? root.theme.iconLauncher : ""
                glyphSize: 26
                moduleHeight: 30
                glyphColor: root.theme ? root.theme.m3onSurface : "#ffffff"
                Layout.alignment: Qt.AlignHCenter
                onClicked: root.launcherRequested()
            }

            Workspaces {
                theme: root.theme
                niri: root.niri
                outputName: root.screen ? root.screen.name : ""
                Layout.alignment: Qt.AlignHCenter
            }

            Item { Layout.fillHeight: true }

            ActiveWindow {
                theme: root.theme
                niri: root.niri
                appIcons: root.appIcons
                Layout.alignment: Qt.AlignHCenter
                Layout.fillHeight: false
            }
            Item { Layout.fillHeight: true }

            Tray {
                theme: root.theme
                Layout.alignment: Qt.AlignHCenter
            }

            ClipboardIcon {
                theme: root.theme
                Layout.alignment: Qt.AlignHCenter
                onClicked: root.popoutRequested("clipboard", mapToItem(null, width / 2, height / 2).y)
                onHoverChanged: hovered => root.popoutHovered("clipboard", mapToItem(null, width / 2, height / 2).y, hovered)
            }

            Clock {
                theme: root.theme
                use24h: root.settings ? root.settings.clock24h : false
                Layout.alignment: Qt.AlignHCenter
            }
            StatusIcons {
                theme: root.theme
                Layout.alignment: Qt.AlignHCenter
                onPopoutRequested: (name, y) => root.popoutRequested(name, y)
                onPopoutHover: (name, y, hovered) => root.popoutHovered(name, y, hovered)
            }

            BarIcon {
                id: powerBtn
                theme: root.theme
                glyph: root.theme ? root.theme.iconPower : ""
                glyphSize: 21
                moduleHeight: 32
                glyphColor: root.theme ? root.theme.error : "#ff8080"
                Layout.alignment: Qt.AlignHCenter
                onClicked: root.sessionRequested()
                onHoverChanged: hovered => root.sessionHovered(hovered)
            }
        }
    }
}
