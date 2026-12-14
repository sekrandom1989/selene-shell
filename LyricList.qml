import QtQuick
import Quickshell

Item {
    id: root

    property var theme
    property var lyrics
    property var media
    property real position: 0
    property bool playing: false

    readonly property var lines: lyrics ? lyrics.lines : []
    readonly property bool synced: lyrics ? lyrics.synced : false
    readonly property bool loading: lyrics ? lyrics.loading : false
    readonly property bool instrumental: lyrics ? lyrics.instr : false
    readonly property bool hasLyrics: lyrics ? lyrics.hasLyrics : false
    property color backColor: theme ? theme.surface : "#171514"

    readonly property int currentIndex: (root.synced && root.playing) || root.synced
        ? (lyrics ? lyrics.indexForTime(root.position) : -1) : -1

    ListView {
        id: list

        anchors.fill: parent
        anchors.topMargin: 18
        anchors.bottomMargin: 18
        clip: true
        spacing: 6
        model: root.lines
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 4000
        currentIndex: root.currentIndex
        visible: root.hasLyrics

        NumberAnimation {
            id: scrollAnim
            target: list
            property: "contentY"
            duration: 420
            easing.bezierCurve: root.theme ? root.theme.easingSpatial : [0.38, 1.21, 0.22, 1.0, 1, 1]
        }

        function focusLine(i) {
            if (i < 0)
                return;
            const item = itemAtIndex(i);
            if (!item) {
                positionViewAtIndex(i, ListView.Center);
                return;
            }
            const target = Math.max(0, Math.min(contentHeight - height,
                item.y + item.height / 2 - height / 2));
            if (Math.abs(target - contentY) < 1)
                return;
            scrollAnim.stop();
            scrollAnim.from = contentY;
            scrollAnim.to = target;
            scrollAnim.start();
        }

        onCurrentIndexChanged: Qt.callLater(focusLine, currentIndex)
        onModelChanged: {
            contentY = 0;
            Qt.callLater(focusLine, currentIndex);
        }

        delegate: Text {
            id: line

            required property var modelData
            required property int index

            readonly property bool current: index === list.currentIndex

            width: list.width
            text: modelData && modelData.text.length > 0 ? modelData.text : ". . ."
            color: root.synced && current
                ? (root.theme ? root.theme.primary : "#e5a887")
                : lineHover.containsMouse
                    ? (root.theme ? root.theme.m3onSurface : "#ece7e1")
                    : (root.theme ? root.theme.outline : "#8f877e")
            font.family: root.theme ? root.theme.textFamily : "sans"
            font.pixelSize: root.synced && current ? 20 : 17
            font.weight: root.synced && current ? Font.DemiBold : Font.Normal
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            opacity: root.synced && !current ? 0.82 : 1

            Behavior on color {
                ColorAnimation { duration: root.theme ? root.theme.durDefault : 200 }
            }
            Behavior on opacity {
                NumberAnimation { duration: root.theme ? root.theme.durDefault : 200 }
            }

            MouseArea {
                id: lineHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: root.synced ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                    if (!root.synced || !root.media)
                        return;
                    const t = root.lyrics.timeForIndex(line.index);
                    Quickshell.execDetached(root.media.command(["position", String(t)]));
                }
            }
        }
    }

    Column {
        anchors.centerIn: parent
        width: parent.width
        spacing: 10
        visible: !root.hasLyrics

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.theme ? (root.loading ? root.theme.iconClockUp : root.theme.iconMusicNote) : ""
            font.family: root.theme ? root.theme.iconFamily : "monospace"
            font.pixelSize: 40
            renderType: Text.NativeRendering
            color: root.theme ? root.theme.outlineVariant : "#4a443e"
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.loading ? "Loading lyrics…"
                : root.instrumental ? "Instrumental" : "No lyrics found"
            color: root.theme ? root.theme.outline : "#8f877e"
            font.family: root.theme ? root.theme.textFamily : "sans"
            font.pixelSize: 15
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 36
        visible: root.hasLyrics
        gradient: Gradient {
            GradientStop { position: 0; color: root.backColor }
            GradientStop { position: 1; color: Qt.rgba(root.backColor.r, root.backColor.g, root.backColor.b, 0) }
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 36
        visible: root.hasLyrics
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(root.backColor.r, root.backColor.g, root.backColor.b, 0) }
            GradientStop { position: 1; color: root.backColor }
        }
    }
}
