import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    property var theme
    property bool open: false
    signal closeRequested()
    signal hoverChanged(bool hovered)

    readonly property int buttonSize: 84
    readonly property int spacing: 10
    readonly property int pad: 20

    property real offsetScale: open ? 0 : 1

    NumberAnimation {
        id: slide
        target: root
        property: "offsetScale"
    }

    visible: offsetScale < 0.999
    color: "transparent"

    WlrLayershell.namespace: "selene-session"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    onOpenChanged: {
        slide.stop();
        slide.duration = open
            ? (theme ? theme.durEnter : 420)
            : (theme ? theme.durExit : 240);
        slide.easing.bezierCurve = open
            ? (theme ? theme.easingEnter : [0.38, 1.21, 0.22, 1.0, 1, 1])
            : (theme ? theme.easingExit : [0.3, 0.0, 0.8, 0.15]);
        slide.to = open ? 0 : 1;
        slide.start();
        if (open)
            Qt.callLater(() => logoutBtn.forceActiveFocus());
    }

    Component.onCompleted: offsetScale = open ? 0 : 1

    function run(cmd) {
        root.closeRequested();
        Quickshell.execDetached(cmd);
    }

    Rectangle {
        anchors.fill: parent
        color: root.theme ? root.theme.scrim : "#000000"
        opacity: 0.45 * (1 - root.offsetScale)
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.closeRequested()
    }

    FocusScope {
        id: focusScope
        anchors.fill: parent
        focus: root.open

        Keys.onEscapePressed: root.closeRequested()

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: body.implicitWidth + root.pad * 2
            height: body.implicitHeight + root.pad * 2
            radius: root.theme ? root.theme.roundingXLI : 32
            color: root.theme ? root.theme.surfaceContainer : "#1e1c1b"
            border.width: 1
            border.color: root.theme
                ? Qt.rgba(root.theme.outline.r, root.theme.outline.g, root.theme.outline.b, 0.16)
                : Qt.rgba(1, 1, 1, 0.08)
            opacity: 1 - root.offsetScale
            scale: 0.95 + 0.05 * (1 - root.offsetScale)
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.9
                shadowVerticalOffset: 20
                shadowColor: "#000000"
                shadowOpacity: 0.55
            }

            HoverHandler {
                onHoveredChanged: root.hoverChanged(hovered)
            }

            Row {
                id: body
                anchors.centerIn: parent
                spacing: root.spacing

                SessionButton {
                    id: logoutBtn
                    theme: root.theme
                    buttonSize: root.buttonSize
                    glyph: root.theme ? root.theme.iconLogout : ""
                    label: "Log out"
                    KeyNavigation.right: shutdownBtn
                    onActivated: root.run(["niri", "msg", "action", "quit", "--skip-confirmation"])
                }

                SessionButton {
                    id: shutdownBtn
                    theme: root.theme
                    buttonSize: root.buttonSize
                    glyph: root.theme ? root.theme.iconPower : ""
                    label: "Shut down"
                    KeyNavigation.left: logoutBtn
                    KeyNavigation.right: hibernateBtn
                    onActivated: root.run(["sh", Quickshell.shellPath("scripts/session-action.sh"), "poweroff"])
                }

                SessionButton {
                    id: hibernateBtn
                    theme: root.theme
                    buttonSize: root.buttonSize
                    glyph: root.theme ? root.theme.iconHibernate : ""
                    label: "Hibernate"
                    KeyNavigation.left: shutdownBtn
                    KeyNavigation.right: rebootBtn
                    onActivated: root.run(["sh", Quickshell.shellPath("scripts/session-action.sh"), "hibernate"])
                }

                SessionButton {
                    id: rebootBtn
                    theme: root.theme
                    buttonSize: root.buttonSize
                    glyph: root.theme ? root.theme.iconRestart : ""
                    label: "Reboot"
                    KeyNavigation.left: hibernateBtn
                    KeyNavigation.right: catTile
                    onActivated: root.run(["sh", Quickshell.shellPath("scripts/session-action.sh"), "reboot"])
                }

                Item {
                    id: divider
                    width: 1
                    height: Math.round(root.buttonSize * 0.55)
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.centerIn: parent
                        width: 1
                        height: parent.height
                        color: root.theme
                            ? Qt.rgba(root.theme.outline.r, root.theme.outline.g, root.theme.outline.b, 0.18)
                            : Qt.rgba(1, 1, 1, 0.1)
                    }
                }

                Item {
                    id: catTile
                    width: root.buttonSize
                    height: root.buttonSize
                    anchors.verticalCenter: parent.verticalCenter
                    KeyNavigation.left: rebootBtn

                    AnimatedImage {
                        anchors.centerIn: parent
                        width: Math.round(root.buttonSize * 0.66)
                        height: width
                        source: Quickshell.shellPath("assets/bongocat.gif")
                        sourceSize.width: Math.round(width * (root.screen ? root.screen.devicePixelRatio : 1))
                        fillMode: AnimatedImage.PreserveAspectFit
                        playing: root.visible
                        asynchronous: true
                        smooth: true
                        opacity: 0.92
                    }
                }
            }
        }
    }

    component SessionButton: Rectangle {
        id: button
        property var theme
        property int buttonSize: 84
        property string glyph: ""
        property string label: ""
        signal activated()

        implicitWidth: buttonSize
        implicitHeight: buttonSize
        radius: hover.pressed
            ? (theme ? theme.roundingM : 12)
            : activeFocus
                ? (theme ? theme.roundingXL : 28)
                : (theme ? theme.roundingL : 16)
        color: activeFocus
            ? (theme ? theme.secondaryContainer : "#4a3b2e")
            : hover.containsMouse
                ? (theme ? theme.surfaceContainerHigh : "#302c28")
                : "transparent"

        Behavior on radius {
            NumberAnimation {
                duration: theme ? theme.durSlow : 300
                easing.bezierCurve: theme ? theme.easingSpatialFast : [0.42, 1.67, 0.21, 0.9, 1, 1]
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: theme ? theme.durFast : 150
                easing.bezierCurve: theme ? theme.easingEffectsFast : [0.31, 0.94, 0.34, 1.0, 1, 1]
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 3

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: button.glyph
                color: button.activeFocus
                    ? (button.theme ? button.theme.m3onSecondaryContainer : "#f3e0d0")
                    : (button.theme ? button.theme.m3onSurface : "#ece7e1")
                font.family: button.theme ? button.theme.iconFamily : "monospace"
                font.pixelSize: Math.round(button.buttonSize * 0.4)
                Behavior on color {
                    ColorAnimation { duration: 150 }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: button.label
                color: button.activeFocus
                    ? (button.theme ? button.theme.m3onSecondaryContainer : "#f3e0d0")
                    : (button.theme ? button.theme.m3onSurfaceVariant : "#cccccc")
                font.family: button.theme ? button.theme.fontFamily : "sans"
                font.pixelSize: 10
                font.weight: Font.Medium
                opacity: button.activeFocus || hover.containsMouse ? 1 : 0.75
            }
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: button.forceActiveFocus()
            onClicked: button.activated()
        }

        Keys.onReturnPressed: button.activated()
        Keys.onEnterPressed: button.activated()
        Keys.onSpacePressed: button.activated()

        Accessible.name: button.label
    }
}
