import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property bool active: true
    property real cpu: 0
    property real mem: 0
    property real disk: 0
    property real battery: 0
    property string batteryState: ""

    property real cpuTemp: 0
    property real gpuPerc: 0
    property real gpuTemp: 0
    property real memUsed: 0
    property real memTotal: 0
    property real diskUsed: 0
    property real diskTotal: 0
    property string cpuName: ""
    property string gpuName: ""

    property real rxBytes: 0
    property real txBytes: 0
    property real downSpeed: 0
    property real upSpeed: 0
    property var netHistory: []

    property real prevRx: -1
    property real prevTx: -1
    property double prevTime: 0

    property string distro: "Linux"
    property string user: ""
    property string host: ""
    property int uptimeSecs: 0
    property string iface: ""
    property string ip: ""

    readonly property string wm: "niri"
    readonly property string uptimeShort: {
        const h = Math.floor(root.uptimeSecs / 3600);
        const m = Math.floor((root.uptimeSecs % 3600) / 60);
        if (h >= 24) {
            const d = Math.floor(h / 24);
            return d + "d " + (h % 24) + "h";
        }
        return h > 0 ? h + "h " + m + "m" : m + "m";
    }

    function cleanGpu(s) {
        let t = s;
        const idx = t.indexOf("] ");
        if (idx >= 0)
            t = t.slice(idx + 2);
        t = t.replace(/ \[.*$/, "");
        t = t.replace(/ \(rev.*$/, "");
        return t.trim();
    }

    function update(text) {
        const l = text.split("\n");
        const n = i => parseFloat(l[i]) || 0;
        root.cpu = n(0);
        root.mem = n(1);
        root.memUsed = n(2);
        root.memTotal = n(3);
        root.disk = n(4);
        root.diskUsed = n(5);
        root.diskTotal = n(6);
        root.battery = n(7);
        root.batteryState = (l[8] || "").trim();
        root.cpuTemp = n(9);
        root.gpuPerc = n(10);
        root.gpuTemp = n(11);
        root.rxBytes = n(12);
        root.txBytes = n(13);
        root.cpuName = (l[14] || "").trim();
        root.gpuName = root.cleanGpu((l[15] || "").trim());

        const now = Date.now();
        if (root.prevRx >= 0 && now > root.prevTime) {
            const dt = (now - root.prevTime) / 1000;
            root.downSpeed = Math.max(0, (root.rxBytes - root.prevRx) / dt);
            root.upSpeed = Math.max(0, (root.txBytes - root.prevTx) / dt);
        }
        if (root.prevRx >= 0) {
            const hist = root.netHistory.slice();
            let max = 1024;
            for (const h of hist) {
                max = Math.max(max, h.down, h.up);
            }
            const target = Math.max(max, root.downSpeed, root.upSpeed);
            if (hist.length === 0)
                root.netMax = target;
            hist.push({ down: root.downSpeed, up: root.upSpeed });
            while (hist.length > 30)
                hist.shift();
            root.netHistory = hist;
            root.netMax = Math.max(1024, target);
        }
        root.prevRx = root.rxBytes;
        root.prevTx = root.txBytes;
        root.prevTime = now;
    }

    property real netMax: 1024

    readonly property string cpuLabel: root.cpuName.length > 0 ? root.cpuName : "CPU"
    readonly property string gpuLabel: root.gpuName.length > 0 ? root.gpuName : "GPU"

    Process {
        id: resProc
        running: true
        command: ["sh", "-c",
            "c1=$(awk '/^cpu /{print $2+$3+$4\" \"$5+$6}' /proc/stat); sleep 0.25; " +
            "c2=$(awk '/^cpu /{print $2+$3+$4\" \"$5+$6}' /proc/stat); " +
            "awk -v a=\"$c1\" -v b=\"$c2\" 'BEGIN{split(a,x,\" \");split(b,y,\" \");t=(y[1]-x[1])+(y[2]-x[2]);printf \"%.0f\\n\",(t>0?100*(y[1]-x[1])/t:0)}'; " +
            "awk '/MemTotal/{t=$2}/MemAvailable/{av=$2}END{if(t>0)printf \"%.0f\\n%.2f\\n%.2f\\n\",100*(t-av)/t,(t-av)/1048576,t/1048576;else printf \"0\\n0\\n0\\n\"}' /proc/meminfo; " +
            "df -kP / | awk 'NR==2{gsub(/%/,\"\",$5);printf \"%s\\n%.2f\\n%.2f\\n\",$5,$3/1048576,$2/1048576}'; " +
            "B=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1); " +
            "if [ -n \"$B\" ]; then cat \"$B/capacity\"; cat \"$B/status\"; else echo 0; echo '-'; fi; " +
            "tc=0; for h in /sys/class/hwmon/hwmon*; do [ \"$(cat $h/name 2>/dev/null)\" = \"k10temp\" ] && tc=$(awk '{printf \"%.0f\",$1/1000}' \"$h/temp1_input\" 2>/dev/null); done; echo \"${tc:-0}\"; " +
            "g=$(cat /sys/class/drm/card*/device/gpu_busy_percent 2>/dev/null | head -1); echo \"${g:-0}\"; " +
            "gt=0; for h in /sys/class/hwmon/hwmon*; do [ \"$(cat $h/name 2>/dev/null)\" = \"amdgpu\" ] && gt=$(awk '{printf \"%.0f\",$1/1000}' \"$h/temp1_input\" 2>/dev/null); done; echo \"${gt:-0}\"; " +
            "awk -F'[: ]+' '/^[ ]*[a-z0-9]+:/{if($2!=\"lo\"){rx+=$3;tx+=$11}}END{printf \"%d\\n%d\\n\",rx,tx}' /proc/net/dev; " +
            "awk -F': ' '/model name/{print $2; exit}' /proc/cpuinfo | sed 's/(R)//g;s/(TM)//g;s/ CPU//g;s/^ *//;s/ *$//'; " +
            "if command -v lspci >/dev/null 2>&1; then lspci | awk -F': ' '/VGA|3D controller/{print $2; exit}'; else echo amdgpu; fi"]
        stdout: StdioCollector {
            onStreamFinished: root.update(text)
        }
    }

    Timer {
        interval: 1500
        running: root.active
        repeat: true
        onTriggered: if (!resProc.running)
            resProc.running = true
    }

    onActiveChanged: if (active)
        resProc.running = true

    Process {
        id: infoProc
        running: true
        command: ["sh", "-c",
            ". /etc/os-release 2>/dev/null; echo \"${PRETTY_NAME:-Linux}\"; " +
            "id -un; cat /etc/hostname 2>/dev/null; " +
            "awk '{print int($1)}' /proc/uptime; " +
            "ip -4 route get 1.1.1.1 2>/dev/null | awk '{print $5; print $7; exit}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n");
                root.distro = (l[0] || "Linux").trim();
                root.user = (l[1] || "").trim();
                root.host = (l[2] || "").trim();
                root.uptimeSecs = parseInt(l[3] || "0") || 0;
                root.iface = (l[4] || "").trim();
                root.ip = (l[5] || "").trim();
            }
        }
    }
}
