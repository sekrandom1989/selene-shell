pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var lockRoot
    property var pam
    property var theme
    property string wallpaper: ""

    readonly property real sc: Math.max(0.7, Math.min(1.35, height / 900))
    readonly property real pad: Math.round(28 * root.sc)
    readonly property real gap: Math.round(18 * root.sc)
    readonly property real clockSize: Math.round(112 * root.sc)
    readonly property real sideWidth: Math.round(304 * root.sc)
    readonly property real iconSize: Math.round(128 * root.sc)
    readonly property real art: Math.round(56 * root.sc)
    readonly property real button: Math.round(40 * root.sc)
    readonly property real cardWidth: Math.min(Math.round(width * 0.63), Math.round(880 * root.sc))

    property bool introPlayed: false
    property var now: new Date()

    Component.onCompleted: {
        Qt.callLater(() => field.forceActiveFocus());
        Qt.callLater(root.playIntro);
    }

    onWidthChanged: if (!root.introPlayed)
        Qt.callLater(root.playIntro)
    onHeightChanged: if (!root.introPlayed)
        Qt.callLater(root.playIntro)

    function playIntro() {
        if (root.width <= 0 || root.height <= 0)
            return;
        root.introPlayed = true;
        background.opacity = 0;
        card.scale = 0.94;
        card.opacity = 0;
        lockIconBox.opacity = 1;
        lockIcon.rotation = 0;
        initAnim.restart();
    }

    Weather { id: wx }
    MediaInfo { id: media }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: root.now = new Date()
    }

    readonly property string timeStr: Qt.formatTime(root.now, "HH:mm")
    readonly property string dateStr: {
        const days = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"];
        const months = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"];
        return (days[root.now.getDay()] + " · " + root.now.getDate() + " " + months[root.now.getMonth()]).toUpperCase();
    }

    readonly property string artSource: {
        const art = media.artUrl;
        if (!art)
            return "";
        return art.indexOf("://") >= 0 ? art : "file://" + art;
    }

    function fmtTime(seconds) {
        const total = Math.max(0, Math.floor(seconds));
        const m = Math.floor(total / 60);
        const sec = total % 60;
        return (m < 10 ? "0" + m : "" + m) + ":" + (sec < 10 ? "0" + sec : "" + sec);
    }

    function mediaAct(args) {
        Quickshell.execDetached(media.command(args));
        mediaRefresh.restart();
    }

    Timer {
        id: mediaRefresh
        interval: 400
        onTriggered: media.refresh()
    }

    readonly property bool wallpaperIsVideo: /\.(mp4|webm|mkv|mov|avi)$/i.test(root.wallpaper)
    property bool videoFrameReady: false
    readonly property string videoFramePath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/selene-lock-frame.jpg"

    Process {
        id: frameProc
        command: ["ffmpeg", "-y", "-ss", "0", "-i", root.wallpaper,
                  "-frames:v", "1", "-vf", "scale=1600:-2", root.videoFramePath]
        onExited: code => root.videoFrameReady = code === 0

        Component.onCompleted: if (root.wallpaperIsVideo && root.wallpaper.length > 0)
            running = true
    }

    onWallpaperChanged: {
        root.videoFrameReady = false;
        if (root.wallpaperIsVideo && root.wallpaper.length > 0)
            frameProc.running = true;
    }

    Item {
        id: background
        anchors.fill: parent
        opacity: 0

        Rectangle {
            anchors.fill: parent
            color: root.theme ? root.theme.surface : "#12100e"
        }

        Image {
            anchors.fill: parent
            source: !root.wallpaperIsVideo
                    ? (root.wallpaper.length > 0 ? "file://" + encodeURI(root.wallpaper) : "")
                    : (root.videoFrameReady ? "file://" + root.videoFramePath : "")
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
            layer.enabled: true
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 1
                blurMax: 64
            }
        }

        Rectangle {
            anchors.fill: parent
            color: root.theme ? root.theme.surface : "#12100e"
            opacity: root.wallpaperIsVideo ? (root.videoFrameReady ? 0.5 : 0.92) : 0.54
        }
    }

    Rectangle {
        id: card

        anchors.centerIn: parent
        width: root.cardWidth
        height: body.implicitHeight + root.pad * 2
        radius: root.theme ? root.theme.roundingXLI : 32
        color: root.theme ? root.theme.surfaceContainerLow : "#1c1a19"
        opacity: 0
        scale: 0.94
        border.width: 1
        border.color: root.theme
            ? Qt.rgba(root.theme.outline.r, root.theme.outline.g, root.theme.outline.b, 0.12)
            : Qt.rgba(1, 1, 1, 0.06)

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 0.9
            shadowVerticalOffset: 18
            shadowColor: "#000000"
            shadowOpacity: 0.55
        }

        Row {
            id: body
            anchors.fill: parent
            anchors.margins: root.pad
            spacing: root.gap

            Column {
                id: sideCol
                width: root.sideWidth
                spacing: root.gap

                Rectangle {
                    id: weatherCard
                    width: parent.width
                    height: weatherCol.implicitHeight + root.pad * 1.4
                    radius: root.theme ? root.theme.roundingXL : 28
                    color: root.theme ? root.theme.surfaceContainer : "#242220"

                    Column {
                        id: weatherCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: root.pad * 0.8
                        spacing: Math.round(2 * root.sc)

                        Row {
                            width: parent.width
                            spacing: Math.round(10 * root.sc)

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.theme ? root.theme.iconCloud : ""
                                color: root.theme ? root.theme.primary : "#ffffff"
                                font.family: root.theme ? root.theme.iconFamily : "mono"
                                font.pixelSize: Math.round(30 * root.sc)
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: wx.temp + "°"
                                color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: Math.round(34 * root.sc)
                                font.weight: Font.DemiBold
                            }
                        }

                        Text {
                            width: parent.width
                            text: wx.description
                            color: root.theme ? root.theme.m3onSurface : "#ffffff"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: Math.round(13 * root.sc)
                        }

                        Text {
                            width: parent.width
                            text: wx.area
                            color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: Math.round(11 * root.sc)
                            elide: Text.ElideRight
                        }
                    }
                }

                Rectangle {
                    id: mediaCard
                    width: parent.width
                    height: mediaTop.implicitHeight + mediaBottom.implicitHeight + root.gap + root.pad * 1.6
                    radius: root.theme ? root.theme.roundingXL : 28
                    color: root.theme ? root.theme.surfaceContainer : "#242220"
                    visible: media.hasMedia

                    Column {
                        id: mediaTop
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: root.pad * 0.8
                        spacing: Math.round(12 * root.sc)

                        Row {
                            width: parent.width
                            spacing: Math.round(12 * root.sc)

                            Rectangle {
                                width: root.art
                                height: root.art
                                radius: root.theme ? root.theme.roundingM : 12
                                color: root.theme ? root.theme.surfaceContainerHighest : "#333333"
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    source: root.artSource
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    visible: status === Image.Ready
                                }
                            }

                            Column {
                                width: Math.max(0, parent.width - root.art - root.gap)
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Math.round(2 * root.sc)

                                Text {
                                    width: parent.width
                                    text: media.title.length > 0 ? media.title : "Nothing playing"
                                    color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                    font.family: root.theme ? root.theme.fontFamily : "sans"
                                    font.pixelSize: Math.round(14 * root.sc)
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: media.artist.length > 0 ? media.artist : media.album
                                    color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                                    font.family: root.theme ? root.theme.fontFamily : "sans"
                                    font.pixelSize: Math.round(12 * root.sc)
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    Column {
                        id: mediaBottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: root.pad * 0.8
                        spacing: Math.round(12 * root.sc)

                        Row {
                            id: controls
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: Math.round(10 * root.sc)

                            TransportButton {
                                glyph: root.theme ? root.theme.iconPrev : ""
                                onActivated: root.mediaAct(["previous"])
                            }

                            TransportButton {
                                glyph: media.playing
                                    ? (root.theme ? root.theme.iconPause : "")
                                    : (root.theme ? root.theme.iconPlay : "")
                                accent: true
                                onActivated: root.mediaAct(["play-pause"])
                            }

                            TransportButton {
                                glyph: root.theme ? root.theme.iconNext : ""
                                onActivated: root.mediaAct(["next"])
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: Math.round(4 * root.sc)
                            radius: height / 2
                            color: root.theme ? root.theme.surfaceContainerHighest : "#3a3836"

                            Rectangle {
                                width: parent.width * media.progress
                                height: parent.height
                                radius: parent.radius
                                color: root.theme ? root.theme.primary : "#ffffff"
                            }
                        }

                        Row {
                            width: parent.width

                            Text {
                                id: elapsed
                                text: root.fmtTime(media.position)
                                color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                                font.family: root.theme ? root.theme.monoFamily : "mono"
                                font.pixelSize: Math.round(10 * root.sc)
                            }

                            Item {
                                width: Math.max(0, parent.width - elapsed.width - total.width)
                                height: 1
                            }

                            Text {
                                id: total
                                text: media.lengthKnown ? root.fmtTime(media.length) : "--:--"
                                color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                                font.family: root.theme ? root.theme.monoFamily : "mono"
                                font.pixelSize: Math.round(10 * root.sc)
                            }
                        }
                    }
                }
            }

            Item {
                width: body.width - sideCol.width - body.spacing
                height: body.implicitHeight
                implicitHeight: clockCol.implicitHeight

                Column {
                    id: clockCol
                    anchors.centerIn: parent
                    width: parent.width
                    spacing: Math.round(6 * root.sc)

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: root.timeStr
                        color: root.theme ? root.theme.m3onSurface : "#ffffff"
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: root.clockSize
                        font.weight: Font.DemiBold
                        font.letterSpacing: -4
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: root.dateStr
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#cccccc"
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: Math.round(12 * root.sc)
                        font.weight: Font.Medium
                        font.letterSpacing: 1.4
                    }

                    Item {
                        width: 1
                        height: Math.round(30 * root.sc)
                    }

                    Rectangle {
                        id: passwordBox
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(Math.round(320 * root.sc), parent.width - root.pad)
                        height: Math.round(46 * root.sc)
                        radius: height / 2
                        color: field.text.length > 0 || root.lockRoot.authenticating
                            ? (root.theme ? root.theme.surfaceContainerHighest : "#333130")
                            : (root.theme ? root.theme.surfaceContainerHigh : "#2a2826")
                        border.width: field.activeFocus ? 1.5 : 0
                        border.color: root.theme ? root.theme.primary : "#ffffff"

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(18 * root.sc)
                            anchors.rightMargin: Math.round(18 * root.sc)
                            spacing: 10

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.theme ? root.theme.iconLock : ""
                                color: root.theme ? root.theme.m3onSurfaceVariant : "#cccccc"
                                font.family: root.theme ? root.theme.iconFamily : "monospace"
                                font.pixelSize: root.theme ? root.theme.iconSmall : 18
                            }

                            Item {
                                width: parent.width - 46
                                height: parent.height

                                TextInput {
                                    id: field
                                    anchors.fill: parent
                                    verticalAlignment: TextInput.AlignVCenter
                                    echoMode: TextInput.Password
                                    color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                    selectionColor: root.theme ? root.theme.primary : "#ffffff"
                                    selectedTextColor: root.theme ? root.theme.m3onPrimary : "#000000"
                                    font.family: root.theme ? root.theme.fontFamily : "sans"
                                    font.pixelSize: Math.round(14 * root.sc)
                                    focus: true
                                    onActiveFocusChanged: {
                                        if (!activeFocus && root.lockRoot && root.lockRoot.locked)
                                            Qt.callLater(() => forceActiveFocus());
                                    }
                                    onAccepted: {
                                        root.lockRoot.submit(text);
                                        text = "";
                                        forceActiveFocus();
                                    }
                                }

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    visible: field.text.length === 0
                                    text: root.lockRoot.authenticating ? "Authenticating…" : "Password"
                                    color: root.theme ? root.theme.m3onSurfaceVariant : "#999999"
                                    font.family: root.theme ? root.theme.fontFamily : "sans"
                                    font.pixelSize: Math.round(14 * root.sc)
                                }
                            }
                        }
                    }

                    Text {
                        id: stateMessage
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        readonly property bool failed: root.lockRoot.errorText.length > 0
                        text: failed
                            ? root.lockRoot.errorText
                            : root.lockRoot.authenticating
                                ? "Authenticating…"
                                : root.lockRoot.unlocking
                                    ? "Unlocked"
                                    : "Locked"
                        color: failed
                            ? (root.theme ? root.theme.error : "#ff8080")
                            : (root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa")
                        opacity: failed || root.lockRoot.authenticating ? 1 : 0.72
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: Math.round(11 * root.sc)
                        font.weight: Font.Medium
                        font.letterSpacing: 0.2

                        Behavior on color {
                            ColorAnimation { duration: 180 }
                        }
                        Behavior on opacity {
                            NumberAnimation { duration: 220 }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: lockIconBox
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        radius: root.theme ? root.theme.roundingXXL : 48
        color: root.theme ? root.theme.surfaceContainer : "#12100e"
        opacity: 1
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 0.85
            shadowVerticalOffset: 10
            shadowColor: "#000000"
            shadowOpacity: 0.55
        }

        Text {
            id: lockIcon
            anchors.centerIn: parent
            text: root.theme ? root.theme.iconLock : ""
            color: root.theme ? root.theme.m3onSurface : "#ffffff"
            font.family: root.theme ? root.theme.iconFamily : "monospace"
            font.pixelSize: Math.round(56 * root.sc)
        }
    }

    SequentialAnimation {
        id: initAnim

        ParallelAnimation {
            NumberAnimation {
                target: background
                property: "opacity"
                from: 0
                to: 1
                duration: 320
            }
            NumberAnimation {
                target: lockIconBox
                property: "opacity"
                from: 1
                to: 0
                duration: 240
            }
            NumberAnimation {
                target: lockIcon
                property: "rotation"
                from: 0
                to: 180
                duration: 320
                easing.type: Easing.OutCubic
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: card
                property: "opacity"
                from: 0
                to: 1
                duration: 260
            }
            NumberAnimation {
                target: card
                property: "scale"
                from: 0.94
                to: 1
                duration: 340
                easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
            }
        }
    }

    Connections {
        target: root.lockRoot

        function onUnlockingChanged() {
            if (root.lockRoot.unlocking)
                unlockAnim.start();
        }
    }

    SequentialAnimation {
        id: unlockAnim

        ParallelAnimation {
            NumberAnimation {
                target: card
                property: "opacity"
                to: 0
                duration: 170
            }
            NumberAnimation {
                target: card
                property: "scale"
                to: 0.97
                duration: 200
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: lockIconBox
                property: "opacity"
                to: 1
                duration: 140
            }
            NumberAnimation {
                target: lockIcon
                property: "rotation"
                to: 0
                duration: 140
            }
        }

        PauseAnimation { duration: 220 }

        ScriptAction {
            script: root.lockRoot.finishUnlock()
        }
    }

    component TransportButton: Rectangle {
        id: transport
        property var theme: root.theme
        property string glyph: ""
        property bool accent: false
        signal activated()

        readonly property int size: root.button
        readonly property bool hot: hoverArea.containsMouse

        width: size
        height: size
        radius: width / 2
        color: accent
            ? (theme ? theme.primary : "#ffffff")
            : hot
                ? (theme ? theme.surfaceContainerHighest : Qt.rgba(1, 1, 1, 0.16))
                : (theme ? theme.surfaceContainerHigh : Qt.rgba(1, 1, 1, 0.08))
        scale: hoverArea.pressed ? 0.92 : 1

        Behavior on color {
            ColorAnimation { duration: 140 }
        }

        Behavior on scale {
            NumberAnimation {
                duration: root.theme ? root.theme.durFast : 150
                easing.bezierCurve: root.theme ? root.theme.easingEffects : [0.34, 0.8, 0.34, 1, 1, 1]
            }
        }

        Text {
            anchors.centerIn: parent
            text: transport.glyph
            color: transport.accent
                ? (transport.theme ? transport.theme.m3onPrimary : "#000000")
                : (transport.theme ? transport.theme.m3onSurface : "#ffffff")
            font.family: transport.theme ? transport.theme.iconFamily : "monospace"
            font.pixelSize: Math.round(transport.size * 0.5)
        }

        MouseArea {
            id: hoverArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: transport.activated()
        }
    }
}
