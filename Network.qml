import QtQuick
import Quickshell.Io

BarIcon {
    id: root
    property bool connected: false
    property bool wired: false
    property string ssid: ""

    interactive: true
    glyph: !connected ? theme.iconWifiOff : (wired ? theme.iconEthernet : theme.iconWifi)
    glyphSize: 20
    glyphColor: root.theme ? root.theme.secondary : "#cccccc"
    moduleHeight: 26
    active: false

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: netProc.running = true
    }

    Component.onCompleted: netProc.running = true

    Process {
        id: netProc
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.connected = false;
                root.wired = false;
                root.ssid = "";
                for (const line of text.split("\n")) {
                    if (line.length === 0) continue;
                    const parts = line.split(":");
                    const type = parts[0] || "";
                    const state = parts[1] || "";
                    if (state !== "connected") continue;
                    if (type === "wifi") {
                        root.connected = true;
                        root.wired = false;
                        root.ssid = parts.slice(2).join(":") || "wifi";
                        return;
                    }
                    if (type === "ethernet" && !root.connected) {
                        root.connected = true;
                        root.wired = true;
                        root.ssid = "LAN";
                    }
                }
            }
        }
    }
}
