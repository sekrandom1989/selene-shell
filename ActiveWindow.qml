import QtQuick
import Quickshell

Item {
    id: root
    property var theme
    property var niri
    property var appIcons

    readonly property string title: (niri && niri.focusedTitle) ? niri.focusedTitle : ""
    readonly property string appId: (niri && niri.focusedAppId) ? niri.focusedAppId : ""
    readonly property bool hasWindow: title.length > 0
    readonly property int maxLength: 190
    readonly property int iconSize: 18
    readonly property int iconGap: 6
    readonly property var fontRef: Qt.font({
        family: theme ? theme.textFamily : "sans",
        pixelSize: theme ? theme.textBody : 16,
        weight: Font.Medium,
        letterSpacing: 0.4
    })

    visible: hasWindow
    implicitWidth: theme ? theme.barInner : 40
    implicitHeight: hasWindow ? iconSize + iconGap + Math.min(maxLength, metrics.advanceWidth + 10) : 0

    Behavior on implicitHeight {
        NumberAnimation { duration: 200; easing.bezierCurve: [0.2, 0, 0, 1] }
    }

    TextMetrics {
        id: metrics
        font: root.fontRef
        text: root.title
    }

    Image {
        id: appIcon
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.iconSize
        height: root.iconSize
        sourceSize.width: root.iconSize * 2
        sourceSize.height: root.iconSize * 2
        source: (root.appIcons && root.appId) ? root.appIcons.iconFor(root.appId) : ""
        visible: status === Image.Ready
        smooth: true
        opacity: 0.9
    }

    Text {
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        visible: appIcon.status !== Image.Ready
        text: root.theme ? root.theme.iconDashboard : ""
        font.family: root.theme ? root.theme.iconFamily : "monospace"
        font.pixelSize: root.iconSize
        renderType: Text.NativeRendering
        color: root.theme ? root.theme.primary : "#ffffff"
        opacity: 0.8
    }

    Item {
        id: titleBox
        anchors.top: appIcon.bottom
        anchors.topMargin: root.iconGap
        width: root.width
        height: Math.max(0, root.height - root.iconSize - root.iconGap)
        clip: true

        Text {
            anchors.centerIn: parent
            rotation: -90
            width: titleBox.height
            text: root.title
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            font: root.fontRef
            renderType: Text.NativeRendering
            color: root.theme ? root.theme.primary : "#ffffff"
        }
    }
}
