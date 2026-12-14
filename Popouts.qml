import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    property var theme
    property string name: ""
    property real anchorY: 0
    readonly property bool open: name.length > 0
    signal closeRequested()
    signal lockRequested()
    signal hoverChanged(bool hovered)

    property bool shown: false
    property string lastKind: ""

    property real prog: 0
    property bool sizing: false

    NumberAnimation {
        id: openAnim
        target: root
        property: "prog"
        onFinished: if (root.open && root.prog > 0.99)
            root.sizing = true
    }

    readonly property string kind: name.length > 0 ? name : lastKind

    readonly property int pad: theme ? theme.paddingL : 16
    readonly property int margin: theme ? theme.borderThickness : 10
    readonly property int slide: 18
    readonly property int frameHeight: contentHost.implicitHeight + root.pad * 2
    readonly property color bg: theme ? theme.surfaceContainer : "#1e1c1b"

    visible: shown
    color: "transparent"

    WlrLayershell.namespace: "selene-popouts"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: open && name === "clipboard" ? WlrKeyboardFocus.Exclusive
                                : open && name === "network" ? WlrKeyboardFocus.OnDemand
                                : WlrKeyboardFocus.None

    anchors {
        left: true
        top: true
    }
    margins {
        left: (theme ? theme.barBand : 60) + 4
        top: Math.max(margin, Math.min(anchorY - margin - root.frameHeight / 2,
                                        (screen ? screen.height : 1080) - root.frameHeight - margin))
    }

    readonly property int contentWidth: kind === "network" ? 320
                                       : kind === "audio" ? 320
                                       : kind === "battery" ? 250
                                       : kind === "clipboard" ? 360 : 0

    implicitWidth: root.contentWidth + root.pad * 2
    implicitHeight: root.frameHeight + root.slide
    mask: Region { item: frame }

    onNameChanged: {
        if (name !== "") {
            hideTimer.stop();
            lastKind = name;
            root.sizing = false;
            shown = true;
            animate(1);
        } else {
            root.sizing = false;
            animate(0);
            hideTimer.restart();
        }
    }

    function animate(target) {
        openAnim.stop();
        openAnim.duration = target > 0
            ? (theme ? theme.durSpatialFast : 300)
            : (theme ? theme.durExit : 240);
        openAnim.easing.bezierCurve = target > 0
            ? (theme ? theme.easingEnter : [0.38, 1.21, 0.22, 1.0, 1, 1])
            : (theme ? theme.easingExit : [0.3, 0.0, 0.8, 0.15]);
        openAnim.to = target;
        openAnim.start();
    }

    Timer {
        id: hideTimer
        interval: theme ? theme.durExit : 240
        onTriggered: root.shown = false
    }

    Rectangle {
        id: frame
        implicitWidth: root.contentWidth + root.pad * 2
        implicitHeight: contentHost.implicitHeight + root.pad * 2
        radius: theme ? theme.roundingXL : 28
        color: root.bg
        border.width: 1
        border.color: theme ? Qt.rgba(theme.outline.r, theme.outline.g, theme.outline.b, 0.18) : "transparent"

        y: (1 - root.prog) * root.slide
        opacity: Math.min(1, Math.max(0, root.prog * 1.8))
        Behavior on implicitWidth {
            enabled: root.sizing
            NumberAnimation {
                duration: root.theme ? root.theme.durDefault : 200
                easing.bezierCurve: root.theme ? root.theme.easingStandard : [0.2, 0.0, 0.0, 1.0]
            }
        }
        Behavior on implicitHeight {
            enabled: root.sizing
            NumberAnimation {
                duration: root.theme ? root.theme.durDefault : 200
                easing.bezierCurve: root.theme ? root.theme.easingStandard : [0.2, 0.0, 0.0, 1.0]
            }
        }
        HoverHandler {
            id: frameHover
            onHoveredChanged: root.hoverChanged(hovered)
        }

        FocusScope {
            anchors.fill: parent
            anchors.margins: root.pad
            focus: root.open

            Keys.onEscapePressed: root.closeRequested()

            Item {
                id: contentHost
                anchors.fill: parent
                readonly property Item current: root.kind === "network" ? networkItem
                                              : root.kind === "audio" ? audioItem
                                              : root.kind === "battery" ? batteryItem
                                              : root.kind === "clipboard" ? clipboardItem : null
                implicitHeight: current ? current.implicitHeight : 0

                PopoutNetwork {
                    id: networkItem
                    anchors.fill: parent
                    visible: root.kind === "network"
                    theme: root.theme
                    onCloseRequested: root.closeRequested()
                }

                PopoutAudio {
                    id: audioItem
                    anchors.fill: parent
                    visible: root.kind === "audio"
                    theme: root.theme
                    onCloseRequested: root.closeRequested()
                }

                PopoutBattery {
                    id: batteryItem
                    anchors.fill: parent
                    visible: root.kind === "battery"
                    theme: root.theme
                }

                PopoutClipboard {
                    id: clipboardItem
                    anchors.fill: parent
                    visible: root.kind === "clipboard"
                    active: root.open && root.kind === "clipboard"
                    theme: root.theme
                    onCloseRequested: root.closeRequested()
                }
            }
        }
    }

}
