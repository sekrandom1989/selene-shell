import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var theme

    readonly property string font: root.theme ? root.theme.fontFamily : "sans"
    readonly property string iconFont: root.theme ? root.theme.iconFamily : "monospace"
    readonly property color labelColor: root.theme ? root.theme.m3onSurface : "#ffffff"
    readonly property color mutedColor: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
    readonly property color fieldColor: root.theme ? root.theme.surfaceContainerLow : "#242220"
    readonly property color cardColor: root.theme ? root.theme.surfaceContainerHigh : "#2a2826"

    property var zones: []
    property string currentZone: ""
    property string filter: ""
    property string selectedZone: ""
    property string zoneStatus: ""
    property string pendingZone: ""

    readonly property var filteredZones: {
        const f = root.filter.trim().toLowerCase();
        if (f.length === 0)
            return root.zones;
        const out = [];
        for (const zone of root.zones) {
            if (zone.toLowerCase().indexOf(f) >= 0)
                out.push(zone);
        }
        return out;
    }

    function choose(zone) {
        root.selectedZone = zone;
    }

    function applyZone() {
        if (root.selectedZone.length === 0)
            return;
        root.pendingZone = root.selectedZone;
        root.zoneStatus = "Asking for permission…";
        zoneApply.command = ["pkexec", "sh", Quickshell.shellPath("scripts/set-timezone.sh"), root.pendingZone];
        zoneApply.running = true;
    }

    Process {
        id: zoneList
        command: ["sh", "-c",
            "cd /usr/share/zoneinfo 2>/dev/null && find . -maxdepth 2 -type f | sed 's|^\\./||' | grep -E '^[A-Z][A-Za-z0-9_+-]+/[A-Za-z0-9_+.-]+$' | sort"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.zones = text.split("\n").filter(z => z.length > 0)
        }
    }

    Process {
        id: zoneNow
        command: ["sh", "-c",
            "cat /etc/timezone 2>/dev/null || readlink /etc/localtime 2>/dev/null | sed 's|.*/zoneinfo/||'"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.currentZone = text.trim()
        }
    }

    Process {
        id: zoneApply
        onExited: code => {
            root.zoneStatus = code === 0
                ? "Time zone set to " + root.pendingZone
                : "Could not change the time zone";
            zoneNow.running = true;
        }
    }

    Column {
        anchors.fill: parent
        spacing: 16

        Text {
            text: "Region"
            color: root.labelColor
            font.family: root.font
            font.pixelSize: 26
            font.weight: Font.Medium
        }

        Text {
            text: "Time zone used by the clock, the logs and every app"
            color: root.mutedColor
            font.family: root.font
            font.pixelSize: root.theme ? root.theme.textS : 13
        }

        Rectangle {
            width: parent.width
            height: regionCol.implicitHeight + 32
            radius: 18
            color: root.cardColor

            Column {
                id: regionCol
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                Row {
                    width: parent.width

                    Text {
                        id: zoneTitle
                        text: "Time zone"
                        color: root.labelColor
                        font.family: root.font
                        font.pixelSize: root.theme ? root.theme.textBody : 16
                        font.weight: Font.Medium
                    }

                    Item {
                        width: Math.max(0, parent.width - zoneTitle.width - zoneValue.width)
                        height: 1
                    }

                    Text {
                        id: zoneValue
                        text: root.selectedZone.length > 0
                            ? root.selectedZone
                            : (root.currentZone.length > 0 ? root.currentZone : "unknown")
                        color: root.selectedZone.length > 0
                            ? (root.theme ? root.theme.primary : "#ffffff")
                            : root.mutedColor
                        font.family: root.theme ? root.theme.monoFamily : "monospace"
                        font.pixelSize: root.theme ? root.theme.textS : 13
                        elide: Text.ElideRight
                        width: Math.min(implicitWidth, Math.round(parent.width * 0.55))
                        horizontalAlignment: Text.AlignRight
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 40
                    radius: 20
                    color: root.fieldColor

                    TextInput {
                        id: search
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        verticalAlignment: TextInput.AlignVCenter
                        color: root.labelColor
                        selectionColor: root.theme ? root.theme.primary : "#ffffff"
                        selectedTextColor: root.theme ? root.theme.m3onPrimary : "#000000"
                        font.family: root.font
                        font.pixelSize: root.theme ? root.theme.textS : 13
                        onTextChanged: root.filter = text
                    }

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        verticalAlignment: Text.AlignVCenter
                        visible: search.text.length === 0
                        text: "Search a city or region"
                        color: root.mutedColor
                        font.family: root.font
                        font.pixelSize: root.theme ? root.theme.textS : 13
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 208
                    radius: 14
                    color: root.fieldColor
                    clip: true

                    ListView {
                        anchors.fill: parent
                        anchors.margins: 6
                        clip: true
                        model: root.filteredZones
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Rectangle {
                            id: zoneRow
                            required property string modelData

                            width: ListView.view.width
                            height: 32
                            radius: 16
                            color: zoneRow.modelData === root.selectedZone
                                ? (root.theme ? root.theme.primaryContainer : "#3a3836")
                                : zoneHover.containsMouse
                                    ? (root.theme ? root.theme.surfaceContainer : "#242220")
                                    : "transparent"

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: zoneRow.modelData
                                color: zoneRow.modelData === root.selectedZone
                                    ? (root.theme ? root.theme.m3onPrimaryContainer : "#ffffff")
                                    : root.labelColor
                                font.family: root.font
                                font.pixelSize: root.theme ? root.theme.textS : 13
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                visible: zoneRow.modelData === root.currentZone
                                text: root.theme ? root.theme.iconCheck : ""
                                color: root.theme ? root.theme.primary : "#ffffff"
                                font.family: root.iconFont
                                font.pixelSize: 14
                            }

                            MouseArea {
                                id: zoneHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.choose(zoneRow.modelData)
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: 12

                    Text {
                        width: parent.width - applyBtn.width - 12
                        text: root.zoneStatus.length > 0
                            ? root.zoneStatus
                            : "Changing the zone needs administrator rights"
                        color: root.mutedColor
                        font.family: root.font
                        font.pixelSize: root.theme ? root.theme.textS : 13
                        elide: Text.ElideRight
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Rectangle {
                        id: applyBtn
                        width: 92
                        height: 40
                        radius: 20
                        color: root.selectedZone.length > 0
                            ? (root.theme ? root.theme.primary : "#ffffff")
                            : (root.theme ? root.theme.surfaceContainer : "#242220")
                        opacity: root.selectedZone.length > 0 ? 1 : 0.55

                        Text {
                            anchors.centerIn: parent
                            text: "Apply"
                            color: root.selectedZone.length > 0
                                ? (root.theme ? root.theme.m3onPrimary : "#000000")
                                : root.mutedColor
                            font.family: root.font
                            font.pixelSize: root.theme ? root.theme.textS : 13
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.applyZone()
                        }
                    }
                }
            }
        }

        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "The change is written to /etc/localtime and /etc/timezone, so it survives a reboot."
            color: root.mutedColor
            font.family: root.font
            font.pixelSize: root.theme ? root.theme.textS : 13
            opacity: 0.8
        }
    }
}
