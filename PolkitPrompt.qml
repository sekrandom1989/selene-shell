import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit

PanelWindow {
    id: root
    property var theme

    PolkitAgent {
        id: agent
        path: "/org/quickshell/Selene/PolkitAgent"
    }

    readonly property var flow: agent.flow
    readonly property bool requesting: root.flow !== null && !root.flow.isCompleted
    readonly property bool registered: agent.isRegistered

    visible: requesting
    color: "transparent"

    WlrLayershell.namespace: "selene-polkit"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: requesting ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    function submit() {
        if (!root.flow || !root.requesting)
            return;
        root.flow.submit(field.text);
        field.text = "";
    }

    function cancel() {
        if (root.flow)
            root.flow.cancelAuthenticationRequest();
    }

    onRequestingChanged: {
        if (requesting) {
            field.text = "";
            Qt.callLater(() => field.forceActiveFocus());
        }
    }

    Rectangle {
        anchors.fill: parent
        color: root.theme ? root.theme.scrim : "#000000"
        opacity: requesting ? 0.45 : 0
    }

    FocusScope {
        anchors.fill: parent
        focus: root.requesting

        Keys.onEscapePressed: root.cancel()

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.round(420 * Math.max(0.9, Math.min(1.2, root.height / 900)))
            height: body.implicitHeight + 44
            radius: root.theme ? root.theme.roundingXLI : 32
            color: root.theme ? root.theme.surfaceContainer : "#1e1c1b"
            border.width: 1
            border.color: root.theme
                ? Qt.rgba(root.theme.outline.r, root.theme.outline.g, root.theme.outline.b, 0.16)
                : Qt.rgba(1, 1, 1, 0.08)

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.9
                shadowVerticalOffset: 20
                shadowColor: "#000000"
                shadowOpacity: 0.55
            }

            Column {
                id: body
                anchors.centerIn: parent
                width: parent.width - 44
                spacing: 12

                Row {
                    width: parent.width
                    spacing: 12

                    Rectangle {
                        width: 40
                        height: 40
                        radius: 20
                        color: root.theme ? root.theme.primaryContainer : "#333333"

                        Text {
                            anchors.centerIn: parent
                            text: {
                                const name = root.flow ? root.flow.iconName : "";
                                const path = name ? Quickshell.iconPath(name, true) : "";
                                return path.length > 0 ? "" : (root.theme ? root.theme.iconLock : "");
                            }
                            color: root.theme ? root.theme.m3onPrimaryContainer : "#ffffff"
                            font.family: root.theme ? root.theme.iconFamily : "monospace"
                            font.pixelSize: 18
                        }

                        Image {
                            anchors.fill: parent
                            anchors.margins: 8
                            visible: {
                                const name = root.flow ? root.flow.iconName : "";
                                return name.length > 0 && Quickshell.iconPath(name, true).length > 0;
                            }
                            source: root.flow && root.flow.iconName
                                ? "file://" + Quickshell.iconPath(root.flow.iconName, true) : ""
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                        }
                    }

                    Column {
                        width: parent.width - 52
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            width: parent.width
                            text: "Authentication required"
                            color: root.theme ? root.theme.m3onSurface : "#ffffff"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }

                        Text {
                            width: parent.width
                            text: root.flow ? root.flow.message : ""
                            color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 11
                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        }
                    }
                }

                Text {
                    width: parent.width
                    visible: root.flow !== null && root.flow.supplementaryMessage.length > 0
                    text: root.flow ? root.flow.supplementaryMessage : ""
                    color: root.flow && root.flow.supplementaryIsError
                        ? (root.theme ? root.theme.error : "#ff8080")
                        : (root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa")
                    font.family: root.theme ? root.theme.fontFamily : "sans"
                    font.pixelSize: 11
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                }

                Rectangle {
                    width: parent.width
                    height: 42
                    radius: 21
                    color: root.theme ? root.theme.surfaceContainerHigh : "#2a2826"
                    border.width: field.activeFocus ? 1.5 : 0
                    border.color: root.theme ? root.theme.primary : "#ffffff"

                    TextInput {
                        id: field
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: root.flow && !root.flow.responseVisible ? TextInput.Normal : TextInput.Password
                        color: root.theme ? root.theme.m3onSurface : "#ffffff"
                        selectionColor: root.theme ? root.theme.primary : "#ffffff"
                        selectedTextColor: root.theme ? root.theme.m3onPrimary : "#000000"
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 14
                        focus: true
                        onAccepted: root.submit()
                    }

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        verticalAlignment: Text.AlignVCenter
                        visible: field.text.length === 0
                        text: root.flow && root.flow.inputPrompt.length > 0
                            ? root.flow.inputPrompt
                            : "Password"
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#999999"
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 14
                    }
                }

                Row {
                    width: parent.width
                    spacing: 8

                    Item {
                        width: Math.max(0, parent.width - cancelBtn.width - authBtn.width - 16)
                        height: 1
                    }

                    Rectangle {
                        id: cancelBtn
                        width: 92
                        height: 38
                        radius: 19
                        color: cancelHover.containsMouse
                            ? (root.theme ? root.theme.surfaceContainerHighest : "#333333")
                            : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            color: root.theme ? root.theme.m3onSurfaceVariant : "#cccccc"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: cancelHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.cancel()
                        }
                    }

                    Rectangle {
                        id: authBtn
                        width: 116
                        height: 38
                        radius: 19
                        color: root.theme ? root.theme.primary : "#ffffff"

                        Text {
                            anchors.centerIn: parent
                            text: "Authenticate"
                            color: root.theme ? root.theme.m3onPrimary : "#000000"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.submit()
                        }
                    }
                }
            }
        }
    }
}
