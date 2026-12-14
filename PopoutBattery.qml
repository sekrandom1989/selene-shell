import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Column {
    id: root
    property var theme

    spacing: 10
    width: 250
    property int percent: 0
    property bool charging: false
    property bool present: false
    property string profile: ""
    property bool profileAvailable: false

    function formatSeconds(s) {
        if (!s || s <= 0)
            return "";
        const day = Math.floor(s / 86400);
        const hr = Math.floor(s / 3600) % 24;
        const min = Math.floor(s / 60) % 60;
        let out = [];
        if (day > 0)
            out.push(day + (day === 1 ? " day" : " days"));
        if (hr > 0)
            out.push(hr + (hr === 1 ? " hour" : " hours"));
        if (min > 0)
            out.push(min + (min === 1 ? " min" : " mins"));
        return out.join(", ");
    }

    readonly property var dev: UPower.displayDevice
    readonly property bool isLaptop: dev !== null && dev !== undefined && dev.isLaptopBattery
    readonly property real rawPct: (dev && dev.percentage !== undefined) ? dev.percentage : 0

    function sync() {
        const d = UPower.displayDevice;
        if (!d)
            return;
        root.present = d.isLaptopBattery === true;
        const p = d.percentage;
        root.percent = Math.round(p <= 1 ? p * 100 : p);
        root.charging = d.state === UPowerDeviceState.Charging || d.state === UPowerDeviceState.FullyCharged;
    }

    Component.onCompleted: {
        sync();
        profProc.running = true;
    }

    Connections {
        target: UPower.displayDevice
        function onPercentageChanged() { root.sync() }
        function onStateChanged() { root.sync() }
    }

Item { implicitWidth: 250; implicitHeight: 0 }

    Text {
        text: "Battery"
        color: root.theme ? root.theme.m3onSurface : "#ffffff"
        font.family: root.theme ? root.theme.fontFamily : "sans"
        font.pixelSize: root.theme ? root.theme.textBodyMedium : 19
        font.weight: Font.Medium
    }

    Text {
        visible: !root.present
        text: "No battery detected"
        color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
        font.family: root.theme ? root.theme.fontFamily : "sans"
        font.pixelSize: root.theme ? root.theme.textBody : 16
    }

    Item {
        visible: root.present
        width: parent.width
        height: 46

        Text {
            id: pct
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            text: root.percent + "%"
            color: root.theme ? root.theme.m3onSurface : "#ffffff"
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: 32
            font.weight: Font.DemiBold
        }

        Text {
            anchors.left: pct.right
            anchors.leftMargin: 8
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            text: root.charging ? "charging" : (root.percent <= 15 ? "low" : "discharging")
            color: root.percent <= 15 && !root.charging
                 ? (root.theme ? root.theme.error : "#ff8080")
                 : (root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa")
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: root.theme ? root.theme.textS : 13
        }
    }

    Rectangle {
        visible: root.present
        width: parent.width
        height: 8
        radius: 4
        color: root.theme ? root.theme.surfaceContainerHighest : "#3a3836"

        Rectangle {
            width: parent.width * root.percent / 100
            height: parent.height
            radius: 4
            color: root.charging
                 ? (root.theme ? root.theme.primary : "#ffffff")
                 : root.percent <= 15
                   ? (root.theme ? root.theme.error : "#ff8080")
                   : (root.theme ? root.theme.secondary : "#cccccc")
            Behavior on width {
                NumberAnimation {
                    duration: 400
                    easing.bezierCurve: root.theme ? root.theme.easingStandardDecel : [0, 0, 0, 1]
                }
            }
        }
    }

    Text {
        visible: root.present
        width: parent.width
        text: {
            if (!root.dev)
                return "";
            if (root.charging) {
                if (root.percent >= 100)
                    return "Fully charged";
                const t = root.formatSeconds(root.dev.timeToFull);
                return t.length > 0 ? "Time until charged: " + t : "Calculating time until charged…";
            }
            const t = root.formatSeconds(root.dev.timeToEmpty);
            return t.length > 0 ? "Time remaining: " + t : "Calculating remaining battery life…";
        }
        wrapMode: Text.WordWrap
        color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
        font.family: root.theme ? root.theme.fontFamily : "sans"
        font.pixelSize: root.theme ? root.theme.textBody : 16
    }

    Text {
        visible: root.profileAvailable
        text: "Power profile"
        color: root.theme ? root.theme.m3onSurface : "#ffffff"
        font.family: root.theme ? root.theme.fontFamily : "sans"
        font.pixelSize: root.theme ? root.theme.textBody : 16
        font.weight: Font.Medium
        topPadding: 4
    }

    Rectangle {
        visible: root.profileAvailable
        width: parent.width
        height: 40
        radius: 20
        color: root.theme ? root.theme.surfaceContainerHighest : "#3a3836"

        Row {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 4

            Repeater {
                model: [
                    { id: "power-saver", label: "Saver" },
                    { id: "balanced", label: "Balanced" },
                    { id: "performance", label: "Performance" }
                ]

                Rectangle {
                    id: profBtn
                    required property var modelData
                    width: (parent.width - 8) / 3
                    height: parent.height
                    radius: 16
                    color: root.profile === profBtn.modelData.id
                         ? (root.theme ? root.theme.primary : "#ffffff")
                         : "transparent"
                    Behavior on color { ColorAnimation { duration: 200 } }

                    Text {
                        anchors.centerIn: parent
                        text: profBtn.modelData.label
                        color: root.profile === profBtn.modelData.id
                             ? (root.theme ? root.theme.m3onPrimary : "#000000")
                             : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: root.theme ? root.theme.textS : 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached(["powerprofilesctl", "set", profBtn.modelData.id]);
                            profTimer.restart();
                        }
                    }
                }
            }
        }
    }

    Timer {
        id: profTimer
        interval: 400
        onTriggered: profProc.running = true
    }

    Timer {
        interval: 3000
        repeat: true
        running: true
        onTriggered: root.sync()
    }

    Process {
        id: profProc
        command: ["powerprofilesctl", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim();
                if (t.length > 0 && t.indexOf("Failed") === -1 && t.indexOf("Error") === -1) {
                    root.profile = t;
                    root.profileAvailable = true;
                } else {
                    root.profileAvailable = false;
                }
            }
        }
        stderr: StdioCollector {}
    }
}
