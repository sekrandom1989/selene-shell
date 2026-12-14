import QtQuick
import Quickshell

Rectangle {
    id: root
    property var theme
    required property var notification
    property var appIcons
    property int expireMs: 6000
    signal dismissed()
    signal expired()

    readonly property var n: notification
    readonly property var actions: n && n.actions ? n.actions : []
    readonly property bool critical: n && n.urgency === 2
    readonly property bool low: n && n.urgency === 0
    readonly property bool hasImage: n && n.image && n.image.length > 0
    readonly property int iconSize: 42

    property bool expanded: false
    property real dragX: 0

    implicitHeight: inner.implicitHeight + 24
    radius: theme ? theme.roundingL : 16
    color: critical
        ? (theme ? theme.secondaryContainer : "#4a3b2e")
        : (theme ? theme.surfaceContainer : "#262320")

    x: dragX
    Behavior on x {
        enabled: !drag.pressed
        NumberAnimation {
            duration: theme ? theme.durSpatialFast : 350
            easing.bezierCurve: theme ? theme.easingSpatialFast : [0.42, 1.67, 0.21, 0.9, 1, 1]
        }
    }

    Timer {
        id: expire
        interval: root.expireMs
        running: !drag.containsMouse && !root.expanded
        onTriggered: root.expired()
    }

    Item {
        id: inner
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        implicitHeight: column.implicitHeight

        Rectangle {
            id: badge
            width: root.iconSize
            height: root.iconSize
            radius: width / 2
            color: root.critical
                ? (root.theme ? root.theme.error : "#ff8080")
                : root.low
                  ? (root.theme ? root.theme.surfaceContainerHighest : "#3a3531")
                  : (root.theme ? root.theme.secondaryContainer : "#4a3b2e")

            Image {
                id: appIcon
                anchors.centerIn: parent
                width: root.hasImage ? 12 : Math.round(parent.width * 0.6)
                height: width
                sourceSize.width: 64
                sourceSize.height: 64
                source: {
                    if (root.n && root.n.appIcon && root.n.appIcon.length > 0)
                        return Quickshell.iconPath(root.n.appIcon, true);
                    if (root.appIcons && root.n)
                        return root.appIcons.iconFor(root.n.appName);
                    return "";
                }
                visible: status === Image.Ready
                asynchronous: true
            }

            Text {
                anchors.centerIn: parent
                visible: !appIcon.visible
                text: root.theme ? root.theme.iconBell : ""
                color: root.critical
                    ? (root.theme ? root.theme.m3onError : "#690005")
                    : root.low
                      ? (root.theme ? root.theme.m3onSurface : "#ffffff")
                      : (root.theme ? root.theme.m3onSecondaryContainer : "#f3e0d0")
                font.family: root.theme ? root.theme.iconFamily : "monospace"
                font.pixelSize: 20
            }
        }

        Rectangle {
            id: imageBox
            visible: root.hasImage
            anchors.right: parent.right
            anchors.top: parent.top
            width: root.iconSize
            height: root.iconSize
            radius: width / 2
            color: root.critical
                ? (root.theme ? root.theme.error : "#ff8080")
                : (root.theme ? root.theme.secondaryContainer : "#4a3b2e")
            clip: true

            Image {
                anchors.fill: parent
                source: root.n && root.n.image ? root.n.image : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }
        }

        Column {
            id: column
            anchors.left: badge.right
            anchors.leftMargin: 12
            anchors.right: imageBox.visible ? imageBox.left : parent.right
            anchors.rightMargin: 12
            anchors.top: parent.top
            spacing: 2

            Text {
                width: parent.width
                text: root.n && root.n.appName ? root.n.appName : "Notification"
                elide: Text.ElideRight
                color: root.critical
                    ? (root.theme ? root.theme.m3onSecondaryContainer : "#f3e0d0")
                    : (root.theme ? root.theme.outline : "#999999")
                font.family: root.theme ? root.theme.fontFamily : "sans"
                font.pixelSize: root.theme ? root.theme.textS : 13
            }

            Text {
                width: parent.width
                text: root.n ? root.n.summary : ""
                elide: Text.ElideRight
                color: root.critical
                    ? (root.theme ? root.theme.m3onSecondaryContainer : "#f3e0d0")
                    : (root.theme ? root.theme.m3onSurface : "#ffffff")
                font.family: root.theme ? root.theme.fontFamily : "sans"
                font.pixelSize: root.theme ? root.theme.textBodyMedium : 19
                font.weight: Font.Medium
            }

            Text {
                width: parent.width
                visible: text.length > 0
                text: root.n ? root.n.body : ""
                textFormat: /[<*_`#\[\]]/.test(root.n ? root.n.body : "") ? Text.MarkdownText : Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: root.expanded ? 1000 : 2
                elide: root.expanded ? Text.ElideNone : Text.ElideRight
                color: root.critical
                    ? (root.theme ? root.theme.m3onSecondaryContainer : "#f3e0d0")
                    : (root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6")
                font.family: root.theme ? root.theme.fontFamily : "sans"
                font.pixelSize: root.theme ? root.theme.textS : 13
                topPadding: 2
            }
        }

        Row {
            id: actionRow
            anchors.left: badge.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.top: column.bottom
            anchors.topMargin: root.expanded ? 8 : 0
            height: root.expanded && root.actions.length > 0 ? 30 : 0
            spacing: 8
            clip: true

            Repeater {
                model: root.expanded ? root.actions : []

                Rectangle {
                    id: actionBtn
                    required property var modelData
                    width: Math.min(140, actionText.implicitWidth + 24)
                    height: 28
                    radius: 14
                    color: root.theme ? root.theme.primaryContainer : "#5d3a25"

                    Text {
                        id: actionText
                        anchors.centerIn: parent
                        text: actionBtn.modelData.text
                        color: root.theme ? root.theme.m3onPrimaryContainer : "#ffdcc8"
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: root.theme ? root.theme.textS : 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            actionBtn.modelData.invoke();
                            root.dismissed();
                            if (root.n)
                                root.n.dismiss();
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        preventStealing: true
        property real startX: 0
        property bool wasDragged: false

        onPressed: mouse => {
            startX = mouse.x;
            wasDragged = false;
        }
        onPositionChanged: mouse => {
            if (!pressed)
                return;
            const dx = mouse.x - startX;
            if (Math.abs(dx) > 6) {
                wasDragged = true;
                root.dragX = dx;
            }
        }
        onReleased: {
            if (Math.abs(root.dragX) > root.width * 0.35) {
                root.dismissed();
                if (root.n)
                    root.n.dismiss();
            } else {
                root.dragX = 0;
            }
        }
        onClicked: mouse => {
            if (wasDragged)
                return;
            if (mouse.button === Qt.MiddleButton) {
                root.dismissed();
                if (root.n)
                    root.n.dismiss();
                return;
            }
            root.expanded = !root.expanded;
        }
    }
}
