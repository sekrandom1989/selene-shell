import QtQuick

Item {
    id: root

    property var theme
    property var sys

    implicitWidth: 961
    implicitHeight: 374

    readonly property color cardColor: theme ? theme.surfaceContainerHigh : "#302c28"
    readonly property color trackColor: theme ? theme.secondaryContainer : "#4a3b2e"

    function fmtBytes(b) {
        if (!isFinite(b) || b <= 0)
            return "0 B/s";
        const units = ["B/s", "KiB/s", "MiB/s", "GiB/s"];
        let v = b;
        let i = 0;
        while (v >= 1024 && i < units.length - 1) {
            v /= 1024;
            i++;
        }
        return (v < 10 ? v.toFixed(1) : Math.round(v)) + " " + units[i];
    }

    function fmtSize(gib) {
        if (!isFinite(gib) || gib <= 0)
            return "0 GiB";
        return gib < 10 ? gib.toFixed(1) + " GiB" : Math.round(gib) + " GiB";
    }

    Row {
        id: row1

        width: parent.width
        height: 150
        spacing: 12

        HeroCard {
            theme: root.theme
            width: (row1.width - row1.spacing) / 2
            height: row1.height
            title: "CPU"
            subtitle: root.sys ? root.sys.cpuLabel : ""
            icon: root.theme ? root.theme.iconCpu : ""
            usage: root.sys ? root.sys.cpu : 0
            temperature: root.sys ? root.sys.cpuTemp : 0
            accent: root.theme ? root.theme.primary : "#e5a887"
            cardColor: root.cardColor
        }

        HeroCard {
            theme: root.theme
            width: (row1.width - row1.spacing) / 2
            height: row1.height
            title: "GPU"
            subtitle: root.sys ? root.sys.gpuLabel : ""
            icon: root.theme ? root.theme.iconWindow : ""
            usage: root.sys ? root.sys.gpuPerc : 0
            temperature: root.sys ? root.sys.gpuTemp : 0
            accent: root.theme ? root.theme.secondary : "#c9a227"
            cardColor: root.cardColor
        }
    }

    Row {
        id: row2

        y: row1.y + row1.height + 12
        width: parent.width
        height: parent.height - y
        spacing: 12

        Rectangle {
            id: memCard

            width: 190
            height: row2.height
            radius: 16
            color: root.cardColor

            Text {
                id: memTitle
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.leftMargin: 16
                anchors.topMargin: 14
                text: root.theme ? root.theme.iconRam : ""
                font.family: root.theme ? root.theme.iconFamily : "monospace"
                font.pixelSize: 20
                renderType: Text.NativeRendering
                color: root.theme ? root.theme.tertiary : "#c9a227"
            }

            Text {
                anchors.left: memTitle.right
                anchors.leftMargin: 8
                anchors.verticalCenter: memTitle.verticalCenter
                text: "Memory"
                color: root.theme ? root.theme.m3onSurface : "#ece7e1"
                font.family: root.theme ? root.theme.textFamily : "sans"
                font.pixelSize: 16
                font.weight: Font.Medium
            }

            Item {
                id: memGauge

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 6
                width: 122
                height: 122

                Ring {
                    anchors.fill: parent
                    thickness: 9
                    segments: 96
                    startAngle: -225
                    sweep: 270
                    animDuration: 600
                    value: root.sys ? root.sys.mem / 100 : 0
                    fgColor: root.theme ? root.theme.tertiary : "#c9a227"
                    trackColor: root.trackColor
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -8
                    text: root.sys ? Math.round(root.sys.mem) + "%" : "--"
                    color: root.theme ? root.theme.tertiary : "#c9a227"
                    font.family: root.theme ? root.theme.textFamily : "sans"
                    font.pixelSize: 24
                    font.weight: Font.Medium
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 14
                    text: "Used"
                    color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                    font.family: root.theme ? root.theme.textFamily : "sans"
                    font.pixelSize: 11
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                text: root.sys
                    ? root.fmtSize(root.sys.memUsed).replace(" GiB", "") + " / " + root.fmtSize(root.sys.memTotal)
                    : "--"
                color: root.theme ? root.theme.m3onSurface : "#ece7e1"
                font.family: root.theme ? root.theme.textFamily : "sans"
                font.pixelSize: 13
            }
        }

        Rectangle {
            id: diskCard

            width: 300
            height: row2.height
            radius: 48
            color: root.cardColor

            Row {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                spacing: 18

                Item {
                    id: diskGauge

                    width: 122
                    height: 122

                    Ring {
                        anchors.fill: parent
                        thickness: 9
                        segments: 96
                        startAngle: -225
                        sweep: 270
                        animDuration: 600
                        value: root.sys ? root.sys.disk / 100 : 0
                        fgColor: root.theme ? root.theme.secondary : "#c9a227"
                        trackColor: root.trackColor
                    }

                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -10
                        text: root.theme ? root.theme.iconDisk : ""
                        font.family: root.theme ? root.theme.iconFamily : "monospace"
                        font.pixelSize: 22
                        renderType: Text.NativeRendering
                        color: root.theme ? root.theme.secondary : "#c9a227"
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: 16
                        text: root.sys ? Math.round(root.sys.disk) + "%" : "--"
                        color: root.theme ? root.theme.secondary : "#c9a227"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 20
                        font.weight: Font.Medium
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - diskGauge.width - parent.spacing
                    spacing: 4

                    Text {
                        text: "Storage"
                        color: root.theme ? root.theme.m3onSurface : "#ece7e1"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 16
                        font.weight: Font.Medium
                    }

                    Text {
                        text: root.sys
                            ? root.fmtSize(root.sys.diskUsed).replace(" GiB", "") + " / " + root.fmtSize(root.sys.diskTotal)
                            : "--"
                        color: root.theme ? root.theme.secondary : "#c9a227"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 15
                    }

                    Text {
                        text: "Root filesystem"
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 12
                    }
                }
            }
        }

        Rectangle {
            id: netCard

            width: row2.width - memCard.width - diskCard.width - row2.spacing * 2
            height: row2.height
            radius: 28
            color: root.cardColor

            Text {
                id: netTitle
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.leftMargin: 16
                anchors.topMargin: 14
                text: String.fromCodePoint(0xF09AE)
                font.family: root.theme ? root.theme.iconFamily : "monospace"
                font.pixelSize: 20
                renderType: Text.NativeRendering
                color: root.theme ? root.theme.primary : "#e5a887"
            }

            Text {
                anchors.left: netTitle.right
                anchors.leftMargin: 8
                anchors.verticalCenter: netTitle.verticalCenter
                text: "Network"
                color: root.theme ? root.theme.m3onSurface : "#ece7e1"
                font.family: root.theme ? root.theme.textFamily : "sans"
                font.pixelSize: 16
                font.weight: Font.Medium
            }

            Canvas {
                id: spark

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: netTitle.bottom
                anchors.bottom: netRows.top
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.topMargin: 10
                anchors.bottomMargin: 4

                property var hist: root.sys ? root.sys.netHistory : []
                property real maxValue: root.sys ? Math.max(1024, root.sys.netMax) : 1024

                onHistChanged: requestPaint()
                onMaxValueChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    if (!hist || hist.length < 2)
                        return;
                    const n = hist.length;
                    const step = width / 29;
                    const startX = width - (n - 1) * step;

                    function draw(key, colour, alpha) {
                        ctx.beginPath();
                        for (let i = 0; i < n; i++) {
                            const x = startX + i * step;
                            const y = height - Math.min(1, hist[i][key] / maxValue) * height;
                            if (i === 0)
                                ctx.moveTo(x, y);
                            else
                                ctx.lineTo(x, y);
                        }
                        ctx.lineTo(startX + (n - 1) * step, height);
                        ctx.lineTo(startX, height);
                        ctx.closePath();
                        ctx.fillStyle = alpha;
                        ctx.fill();

                        ctx.beginPath();
                        for (let i = 0; i < n; i++) {
                            const x = startX + i * step;
                            const y = height - Math.min(1, hist[i][key] / maxValue) * height;
                            if (i === 0)
                                ctx.moveTo(x, y);
                            else
                                ctx.lineTo(x, y);
                        }
                        ctx.lineWidth = 2;
                        ctx.lineJoin = "round";
                        ctx.lineCap = "round";
                        ctx.strokeStyle = colour;
                        ctx.stroke();
                    }

                    draw("up", root.theme ? root.theme.secondary : "#c9a227", "rgba(201,162,39,0.15)");
                    draw("down", root.theme ? root.theme.tertiary : "#8fb9a8", "rgba(143,185,168,0.20)");
                }
            }

            Column {
                id: netRows

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.bottomMargin: 12
                spacing: 4

                Row {
                    width: parent.width
                    height: 20
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: String.fromCodePoint(0xF01DA)
                        font.family: root.theme ? root.theme.iconFamily : "monospace"
                        font.pixelSize: 17
                        renderType: Text.NativeRendering
                        color: root.theme ? root.theme.tertiary : "#8fb9a8"
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Download"
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 12
                    }

                    Item {
                        width: Math.max(0, parent.width - 26 - 70 - parent.spacing * 2)
                        height: 1
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.sys ? root.fmtBytes(root.sys.downSpeed) : "--"
                        color: root.theme ? root.theme.tertiary : "#8fb9a8"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }
                }

                Row {
                    width: parent.width
                    height: 20
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: String.fromCodePoint(0xF0552)
                        font.family: root.theme ? root.theme.iconFamily : "monospace"
                        font.pixelSize: 17
                        renderType: Text.NativeRendering
                        color: root.theme ? root.theme.secondary : "#c9a227"
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Upload"
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 12
                    }

                    Item {
                        width: Math.max(0, parent.width - 26 - 70 - parent.spacing * 2)
                        height: 1
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.sys ? root.fmtBytes(root.sys.upSpeed) : "--"
                        color: root.theme ? root.theme.secondary : "#c9a227"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }
                }
            }
        }
    }

    component HeroCard: Rectangle {
        id: hero

        property var theme
        property string title: ""
        property string subtitle: ""
        property string icon: ""
        property real usage: 0
        property real temperature: 0
        property color accent: "#e5a887"
        property color cardColor: "#302c28"

        radius: 28
        color: hero.cardColor

        Item {
            id: ringBox

            x: 16
            y: 16
            width: 52
            height: 52

            Ring {
                anchors.fill: parent
                thickness: 4
                segments: 40
                animDuration: 600
                value: Math.max(0, Math.min(1, hero.usage / 100))
                fgColor: hero.accent
                trackColor: hero.theme ? hero.theme.secondaryContainer : "#4a3b2e"
            }

            Text {
                anchors.centerIn: parent
                text: hero.icon
                font.family: hero.theme ? hero.theme.iconFamily : "monospace"
                font.pixelSize: 22
                renderType: Text.NativeRendering
                color: hero.accent
            }
        }

        Column {
            anchors.left: ringBox.right
            anchors.leftMargin: 12
            anchors.right: blob.left
            anchors.rightMargin: 8
            anchors.top: parent.top
            anchors.topMargin: 20
            spacing: 1

            Text {
                width: parent.width
                text: hero.title
                color: hero.accent
                font.family: hero.theme ? hero.theme.textFamily : "sans"
                font.pixelSize: 16
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: hero.subtitle
                color: hero.theme ? hero.theme.m3onSurfaceVariant : "#c7bfb6"
                font.family: hero.theme ? hero.theme.textFamily : "sans"
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        Column {
            anchors.left: parent.left
            anchors.leftMargin: 20
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            spacing: 6

            Row {
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: hero.temperature >= 90 && hero.theme ? String.fromCodePoint(0xF050F) : hero.theme ? hero.theme.iconThermometer : ""
                    font.family: hero.theme ? hero.theme.iconFamily : "monospace"
                    font.pixelSize: 16
                    renderType: Text.NativeRendering
                    color: hero.temperature >= 90
                        ? (hero.theme ? hero.theme.error : "#ffb4a8")
                        : (hero.theme ? hero.theme.m3onSurfaceVariant : "#c7bfb6")
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Math.round(hero.temperature) + " °C"
                    color: hero.theme ? hero.theme.m3onSurface : "#ece7e1"
                    font.family: hero.theme ? hero.theme.textFamily : "sans"
                    font.pixelSize: 14
                }
            }

            Rectangle {
                width: 168
                height: 8
                radius: 4
                color: hero.theme ? hero.theme.secondaryContainer : "#4a3b2e"

                Rectangle {
                    width: Math.max(0, Math.min(parent.width, parent.width * Math.min(1, Math.max(0, hero.temperature) / 100)))
                    height: parent.height
                    radius: 4
                    color: hero.temperature >= 90
                        ? (hero.theme ? hero.theme.error : "#ffb4a8")
                        : hero.accent

                    Behavior on width {
                        NumberAnimation {
                            duration: 600
                            easing.bezierCurve: hero.theme ? hero.theme.easingEffects : [0.34, 0.8, 0.34, 1.0, 1, 1]
                        }
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: blob.horizontalCenter
            anchors.bottom: blob.top
            anchors.bottomMargin: 2
            text: "Usage"
            color: hero.theme ? hero.theme.m3onSurfaceVariant : "#c7bfb6"
            font.family: hero.theme ? hero.theme.textFamily : "sans"
            font.pixelSize: 11
        }

        PerfBlob {
            id: blob

            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 12
            anchors.bottomMargin: 12
            width: 92
            height: 92
            value: Math.max(0, Math.min(1, hero.usage / 100))
            color: hero.theme ? hero.theme.secondaryContainer : "#4a3b2e"
        }

        Text {
            anchors.centerIn: blob
            text: isNaN(hero.usage) ? "…" : Math.round(hero.usage) + "%"
            color: hero.accent
            font.family: hero.theme ? hero.theme.textFamily : "sans"
            font.pixelSize: 22
            font.weight: Font.Medium
        }
    }
}
