import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: root
    property var theme
    signal closeRequested()

    spacing: 8
    width: 320

    property bool wifiEnabled: true
    property var networks: []
    property string wiredName: ""
    property string passwordSsid: ""
    property string statusText: ""
    property string errorText: ""
    property bool busy: false
    property bool scanning: false
    property bool listing: false

Item { implicitWidth: 320; implicitHeight: 0 }

    Item {
        width: parent.width
        height: 32

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Wireless"
            color: root.theme ? root.theme.m3onSurface : "#ffffff"
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: root.theme ? root.theme.textBodyMedium : 19
            font.weight: Font.Medium
        }

        ToggleSwitch {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            theme: root.theme
            checked: root.wifiEnabled
            onToggled: value => {
                root.setWifi(value);
            }
        }
    }

    Text {
        text: root.listing ? "Scanning networks…"
                           : root.networks.length + (root.networks.length === 1 ? " network available" : " networks available")
        color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
        font.family: root.theme ? root.theme.fontFamily : "sans"
        font.pixelSize: root.theme ? root.theme.textS : 13
        visible: root.wifiEnabled
    }

    Rectangle {
        visible: root.wiredName.length > 0
        width: parent.width
        height: 34
        radius: root.theme ? root.theme.roundingM : 12
        color: root.theme ? root.theme.surfaceContainerHigh : "#2a2826"

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: root.theme ? root.theme.iconEthernet : ""
            color: root.theme ? root.theme.primary : "#ffffff"
            font.family: root.theme ? root.theme.iconFamily : "monospace"
            font.pixelSize: 20
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 40
            anchors.right: button.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: "Wired · " + root.wiredName
            elide: Text.ElideRight
            color: root.theme ? root.theme.m3onSurface : "#ffffff"
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: root.theme ? root.theme.textBody : 16
        }

        Rectangle {
            id: button
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            width: 72
            height: 26
            radius: 13
            color: root.theme ? root.theme.surfaceContainerHighest : "#3a3836"

            Text {
                anchors.centerIn: parent
                text: "Off"
                color: root.theme ? root.theme.m3onSurfaceVariant : "#cccccc"
                font.family: root.theme ? root.theme.fontFamily : "sans"
                font.pixelSize: root.theme ? root.theme.textS : 13
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.disconnectWired()
            }
        }
    }

    Column {
        visible: root.passwordSsid.length > 0
        width: parent.width
        spacing: 8

        Text {
            width: parent.width
            text: "Password for " + root.passwordSsid
            elide: Text.ElideRight
            color: root.theme ? root.theme.m3onSurface : "#ffffff"
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: root.theme ? root.theme.textBody : 16
            font.weight: Font.Medium
        }

        Rectangle {
            width: parent.width
            height: 38
            radius: root.theme ? root.theme.roundingS : 8
            color: root.theme ? root.theme.surfaceContainerHighest : "#333333"
            border.width: passField.activeFocus ? 1.5 : 0
            border.color: root.theme ? root.theme.primary : "#ffffff"

            TextInput {
                id: passField
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                color: root.theme ? root.theme.m3onSurface : "#ffffff"
                selectionColor: root.theme ? root.theme.primary : "#ffffff"
                selectedTextColor: root.theme ? root.theme.m3onPrimary : "#000000"
                font.family: root.theme ? root.theme.fontFamily : "sans"
                font.pixelSize: root.theme ? root.theme.textBody : 16
                focus: root.passwordSsid.length > 0
                onAccepted: root.connectTo(root.passwordSsid, text)
                Keys.onEscapePressed: {
                    root.passwordSsid = "";
                    root.errorText = "";
                }
            }
        }

        Row {
            spacing: 8
            width: parent.width

            Rectangle {
                width: (parent.width - 8) / 2
                height: 32
                radius: 16
                color: root.theme ? root.theme.surfaceContainerHigh : "#3a3836"

                Text {
                    anchors.centerIn: parent
                    text: "Cancel"
                    color: root.theme ? root.theme.m3onSurface : "#ffffff"
                    font.family: root.theme ? root.theme.fontFamily : "sans"
                    font.pixelSize: root.theme ? root.theme.textS : 13
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.passwordSsid = "";
                        root.errorText = "";
                    }
                }
            }

            Rectangle {
                width: (parent.width - 8) / 2
                height: 32
                radius: 16
                color: root.theme ? (root.busy ? root.theme.surfaceContainerHighest : root.theme.primaryContainer) : "#ffffff"

                Text {
                    anchors.centerIn: parent
                    text: root.busy ? "Connecting…" : "Connect"
                    color: root.theme ? root.theme.m3onPrimaryContainer : "#000000"
                    font.family: root.theme ? root.theme.fontFamily : "sans"
                    font.pixelSize: root.theme ? root.theme.textS : 13
                    font.weight: Font.Medium
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.connectTo(root.passwordSsid, passField.text)
                }
            }
        }
    }

    Text {
        width: parent.width
        visible: text.length > 0
        text: root.errorText.length > 0 ? root.errorText : root.statusText
        wrapMode: Text.WordWrap
        color: root.errorText.length > 0
             ? (root.theme ? root.theme.error : "#ff8080")
             : (root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa")
        font.family: root.theme ? root.theme.fontFamily : "sans"
        font.pixelSize: root.theme ? root.theme.textS : 13
    }

    Column {
        width: parent.width
        spacing: 2

        Repeater {
            model: root.networks.slice(0, 8)

            Rectangle {
                id: row
                required property var modelData
                width: root.width
                height: 34
                radius: root.theme ? root.theme.roundingM : 12
                color: "transparent"

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: root.theme ? root.theme.m3onSurface : "#ffffff"
                    opacity: hov.containsMouse ? (root.theme ? root.theme.hoverOpacity : 0.08) : 0
                    Behavior on opacity {
                        NumberAnimation { duration: root.theme ? root.theme.durDefault : 200 }
                    }
                }

                Text {
                    id: wifiIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.theme ? root.theme.iconWifi : ""
                    color: row.modelData.active
                         ? (root.theme ? root.theme.primary : "#ffffff")
                         : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                    font.family: root.theme ? root.theme.iconFamily : "monospace"
                    font.pixelSize: 20
                }

                Text {
                    id: lockIcon
                    anchors.left: wifiIcon.right
                    anchors.leftMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    visible: row.modelData.secure
                    text: root.theme ? root.theme.iconLock : ""
                    color: root.theme ? root.theme.m3onSurfaceVariant : "#cccccc"
                    font.family: root.theme ? root.theme.iconFamily : "monospace"
                    font.pixelSize: 13
                }

                Text {
                    anchors.left: lockIcon.visible ? lockIcon.right : wifiIcon.right
                    anchors.leftMargin: 10
                    anchors.right: action.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.ssid
                    elide: Text.ElideRight
                    color: row.modelData.active
                         ? (root.theme ? root.theme.primary : "#ffffff")
                         : (root.theme ? root.theme.m3onSurface : "#ffffff")
                    font.family: root.theme ? root.theme.fontFamily : "sans"
                    font.pixelSize: root.theme ? root.theme.textBody : 16
                    font.weight: row.modelData.active ? Font.Medium : Font.Normal
                }

                Rectangle {
                    id: action
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    radius: 13
                    color: row.modelData.active
                         ? (root.theme ? root.theme.primary : "#ffffff")
                         : (root.theme ? root.theme.surfaceContainerHighest : "#3a3836")

                    Text {
                        anchors.centerIn: parent
                        text: row.modelData.active ? "×" : "+"
                        color: row.modelData.active
                             ? (root.theme ? root.theme.m3onPrimary : "#000000")
                             : (root.theme ? root.theme.m3onSurface : "#ffffff")
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 16
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (row.modelData.active) {
                                root.disconnectWifi();
                            } else if (row.modelData.secure) {
                                root.passwordSsid = row.modelData.ssid;
                                root.errorText = "";
                            } else {
                                root.connectTo(row.modelData.ssid, "");
                            }
                        }
                    }
                }

                MouseArea {
                    id: hov
                    anchors.fill: parent
                    anchors.rightMargin: 34
                    hoverEnabled: true
                }
            }
        }
    }

    Rectangle {
        width: parent.width
        height: 34
        radius: 17
        color: root.theme ? root.theme.primaryContainer : "#ffffff"
        opacity: root.busy ? 0.6 : 1

        Text {
            anchors.centerIn: parent
            text: root.scanning ? "Scanning…" : "Rescan"
            color: root.theme ? root.theme.m3onPrimaryContainer : "#000000"
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: root.theme ? root.theme.textBody : 16
            font.weight: Font.Medium
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.rescan()
        }
    }

    function refresh() {
        if (!radioProc.running)
            radioProc.running = true;
        if (!devProc.running)
            devProc.running = true;
        if (!listProc.running && root.wifiEnabled)
            listProc.running = true;
    }

    function setWifi(on) {
        radioSetProc.command = ["nmcli", "radio", "wifi", on ? "on" : "off"];
        radioSetProc.running = true;
    }

    function rescan() {
        root.scanning = true;
        rescanProc.running = true;
    }

    function connectTo(ssid, password) {
        root.busy = true;
        root.errorText = "";
        root.statusText = "Connecting to " + ssid + "…";
        const args = ["nmcli", "device", "wifi", "connect", ssid];
        if (password && password.length > 0)
            args.push("password", password);
        connectProc.command = args;
        connectProc.running = true;
    }

    function disconnectWifi() {
        root.busy = true;
        root.statusText = "Disconnecting…";
        disconnectProc.command = ["sh", "-c",
            "d=$(nmcli -t -f DEVICE,TYPE,STATE device status | awk -F: '$2==\"wifi\" && $3==\"connected\"{print $1; exit}'); " +
            "[ -n \"$d\" ] && nmcli device disconnect \"$d\""];
        disconnectProc.running = true;
    }

    function disconnectWired() {
        disconnectProc.command = ["sh", "-c",
            "d=$(nmcli -t -f DEVICE,TYPE,STATE device status | awk -F: '$2==\"ethernet\" && $3==\"connected\"{print $1; exit}'); " +
            "[ -n \"$d\" ] && nmcli device disconnect \"$d\""];
        disconnectProc.running = true;
    }

    Timer {
        interval: 6000
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: root.refresh()

    onVisibleChanged: if (visible)
        root.refresh()

    Process {
        id: radioProc
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector {
            onStreamFinished: root.wifiEnabled = text.trim() === "enabled"
        }
    }

    Process {
        id: radioSetProc
        onExited: {
            retry.start();
        }
    }

    Timer {
        id: retry
        interval: 400
        onTriggered: root.refresh()
    }

    Process {
        id: devProc
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                let wired = "";
                for (const line of text.split("\n")) {
                    if (!line)
                        continue;
                    const p = line.split(":");
                    if (p[0] === "ethernet" && p[1] === "connected")
                        wired = p.slice(2).join(":");
                }
                root.wiredName = wired;
            }
        }
    }

    Process {
        id: listProc
        command: ["nmcli", "-t", "-f", "IN-USE,SIGNAL,SECURITY,SSID", "device", "wifi", "list", "--rescan", "no"]
        onRunningChanged: root.listing = running
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    if (!line)
                        continue;
                    const p = line.split(":");
                    if (p.length < 4)
                        continue;
                    let ssid = p.slice(3).join(": ").trim();
                    if (!ssid)
                        continue;
                    const sig = parseInt(p[1]) || 0;
                    out.push({
                        ssid: ssid,
                        signal: sig,
                        secure: p[2].length > 0 && p[2] !== "--",
                        active: p[0].trim() === "*"
                    });
                }
                out.sort((a, b) => {
                    if (a.active !== b.active)
                        return b.active - a.active;
                    return b.signal - a.signal;
                });
                root.networks = out;
            }
        }
    }

    Process {
        id: rescanProc
        command: ["sh", "-c", "nmcli device wifi rescan 2>/dev/null; sleep 2"]
        onExited: {
            root.scanning = false;
            root.refresh();
        }
    }

    Process {
        id: connectProc
        stderr: StdioCollector {
            onStreamFinished: {
                const msg = text.trim();
                if (msg.length > 0)
                    root.errorText = msg.split("\n").pop();
            }
        }
        onExited: code => {
            root.busy = false;
            if (code === 0) {
                root.statusText = "Connected";
                root.passwordSsid = "";
            }
            retry.start();
        }
    }

    Process {
        id: disconnectProc
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    root.errorText = text.trim().split("\n").pop();
            }
        }
        onExited: {
            root.busy = false;
            root.statusText = "";
            retry.start();
        }
    }
}
