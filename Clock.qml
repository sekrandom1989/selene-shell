import QtQuick

Item {
    id: root
    property var theme
    property bool use24h: false
    property date now: new Date()

    readonly property int hour12: ((now.getHours() + 11) % 12) + 1
    readonly property string hourText: root.pad(root.use24h ? now.getHours() : root.hour12)
    readonly property string minuteText: root.pad(now.getMinutes())
    readonly property string suffix: now.getHours() < 12 ? "AM" : "PM"

    function pad(value: int): string {
        return (value < 10 ? "0" : "") + value;
    }

    implicitWidth: theme ? theme.barInner : 40
    implicitHeight: column.implicitHeight + 8

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Column {
        id: column
        anchors.centerIn: parent
        spacing: 0

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: hourLabel.implicitWidth
            height: hourLabel.implicitHeight + 2

            Text {
                id: hourLabel
                anchors.top: parent.top
                anchors.topMargin: 2
                text: root.hourText
                font.family: root.theme ? root.theme.textFamily : "sans"
                font.pixelSize: 17
                font.weight: Font.Medium
                renderType: Text.NativeRendering
                color: root.theme ? root.theme.primary : "#ffffff"
            }

            Text {
                visible: !root.use24h
                anchors.left: hourLabel.right
                anchors.leftMargin: 2
                anchors.bottom: hourLabel.bottom
                anchors.bottomMargin: 3
                text: root.suffix
                font.family: root.theme ? root.theme.textFamily : "sans"
                font.pixelSize: 9
                font.weight: Font.Medium
                renderType: Text.NativeRendering
                color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                opacity: 0.9
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: -5
            text: root.minuteText
            font.family: root.theme ? root.theme.textFamily : "sans"
            font.pixelSize: 17
            font.weight: Font.Medium
            renderType: Text.NativeRendering
            color: root.theme ? root.theme.primary : "#ffffff"
        }
    }
}
