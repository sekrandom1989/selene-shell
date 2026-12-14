import QtQuick
import Quickshell

Item {
    id: root

    property var theme
    property var media
    property bool active: false

    implicitWidth: 961
    implicitHeight: 374

    readonly property bool hasMedia: media ? media.hasMedia : false
    readonly property color backColor: theme ? theme.surface : "#171514"

    Cava {
        id: cava
        active: root.active && root.visible
    }

    Lyrics {
        id: lyrics
    }

    function syncTrack() {
        if (!root.media)
            return;
        lyrics.setTrack(root.media.artist, root.media.title, root.media.album, root.media.length);
    }

    Connections {
        target: root.media

        function onTitleChanged() { root.syncTrack(); }
        function onArtistChanged() { root.syncTrack(); }
        function onAlbumChanged() { root.syncTrack(); }
        function onLengthChanged() { root.syncTrack(); }
    }

    Component.onCompleted: root.syncTrack()

    function fmt(sec) {
        const s = Math.max(0, Math.floor(sec || 0));
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        const r = s % 60;
        const p2 = v => (v < 10 ? "0" : "") + v;
        return h > 0 ? h + ":" + p2(m) + ":" + p2(r) : m + ":" + p2(r);
    }

    function run(args) {
        if (root.media)
            Quickshell.execDetached(root.media.command(args));
    }

    Row {
        id: layout

        x: 20
        y: 20
        width: parent.width - 40
        height: parent.height - 40
        spacing: 24

        CoverVisualiser {
            width: 300
            height: parent.height
            theme: root.theme
            media: root.media
            cava: cava
        }

        Item {
            id: center

            width: parent.width - 300 - 280 - 48
            height: parent.height

            Column {
                id: details

                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                spacing: 4
                visible: root.hasMedia

                Text {
                    width: parent.width
                    text: root.media ? root.media.title : ""
                    color: root.theme ? root.theme.m3onSurface : "#ece7e1"
                    font.family: root.theme ? root.theme.textFamily : "sans"
                    font.pixelSize: 28
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: (root.media && root.media.artist.length > 0) ? root.media.artist : "Unknown artist"
                    color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                    font.family: root.theme ? root.theme.textFamily : "sans"
                    font.pixelSize: 20
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: (root.media && root.media.album.length > 0) ? root.media.album : "Unknown album"
                    color: root.theme ? root.theme.secondary : "#c9a227"
                    font.family: root.theme ? root.theme.textFamily : "sans"
                    font.pixelSize: 18
                    elide: Text.ElideRight
                }

                Item {
                    width: 1
                    height: 24
                }

                Row {
                    id: timeline

                    width: parent.width
                    spacing: 10

                    readonly property bool known: root.media ? root.media.lengthKnown : false
                    readonly property real frac: root.media ? root.media.progress : 0

                    Text {
                        id: posLabel

                        anchors.verticalCenter: parent.verticalCenter
                        width: 44
                        text: root.fmt(root.media ? root.media.position : 0)
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 13
                    }

                    Item {
                        id: slider

                        anchors.verticalCenter: parent.verticalCenter
                        width: timeline.width - 44 * 2 - 20
                        height: 26

                        Rectangle {
                            id: track

                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: sliderHover.containsMouse || sliderDrag.active ? 8 : 6
                            radius: height / 2
                            color: root.theme ? root.theme.outlineVariant : "#4a443e"

                            Behavior on height {
                                NumberAnimation {
                                    duration: root.theme ? root.theme.durFast : 150
                                    easing.bezierCurve: root.theme ? root.theme.easingEffectsFast : [0.31, 0.94, 0.34, 1.0, 1, 1]
                                }
                            }

                            Rectangle {
                                width: Math.max(0, Math.min(track.width, track.width * timeline.frac))
                                height: parent.height
                                radius: parent.radius
                                color: root.theme ? root.theme.primary : "#e5a887"
                            }
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: timeline.known && timeline.frac > 0
                            width: sliderHover.containsMouse || sliderDrag.active ? 14 : 10
                            height: width
                            radius: width / 2
                            x: Math.max(0, Math.min(track.width - width, track.width * timeline.frac - width / 2))
                            color: root.theme ? root.theme.primary : "#e5a887"

                            Behavior on width {
                                NumberAnimation { duration: root.theme ? root.theme.durFast : 150 }
                            }
                        }

                        MouseArea {
                            id: sliderHover

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: timeline.known ? Qt.PointingHandCursor : Qt.ArrowCursor
                        }

                        MouseArea {
                            id: sliderDrag

                            anchors.fill: parent
                            enabled: timeline.known
                            onPressed: mouse => root.seekTo(mouse.x / width)
                            onPositionChanged: mouse => {
                                if (pressed)
                                    root.seekTo(mouse.x / width);
                            }
                        }

                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 44
                        text: timeline.known ? root.fmt(root.media ? root.media.length : 0) : "--:--"
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 13
                    }
                }

                Item {
                    width: 1
                    height: 18
                }

                Row {
                    id: controls

                    spacing: 6

                    RoundButton {
                        theme: root.theme
                        glyph: root.theme ? root.theme.iconShuffle : ""
                        size: 40
                        tonal: root.media ? root.media.shuffle : false
                        onClicked: {
                            const on = root.media ? !root.media.shuffle : false;
                            root.run(["shuffle", on ? "On" : "Off"]);
                        }
                    }

                    RoundButton {
                        theme: root.theme
                        glyph: root.theme ? root.theme.iconPrev : ""
                        size: 48
                        onClicked: root.run(["previous"])
                    }

                    RoundButton {
                        theme: root.theme
                        glyph: root.media && root.media.playing
                            ? (root.theme ? root.theme.iconPause : "")
                            : (root.theme ? root.theme.iconPlay : "")
                        size: 56
                        primary: true
                        onClicked: root.run(["play-pause"])
                    }

                    RoundButton {
                        theme: root.theme
                        glyph: root.theme ? root.theme.iconNext : ""
                        size: 48
                        onClicked: root.run(["next"])
                    }

                    RoundButton {
                        theme: root.theme
                        glyph: root.media && root.media.loop === "Track"
                            ? (root.theme ? root.theme.iconRepeatOne : "")
                            : (root.theme ? root.theme.iconRepeat : "")
                        size: 40
                        tonal: root.media ? root.media.loop !== "None" : false
                        onClicked: {
                            const cur = root.media ? root.media.loop : "None";
                            const next = cur === "None" ? "Track" : cur === "Track" ? "Playlist" : "None";
                            root.run(["loop", next]);
                        }
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                width: parent.width
                spacing: 12
                visible: !root.hasMedia

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.theme ? root.theme.iconMusicNote : ""
                    font.family: root.theme ? root.theme.iconFamily : "monospace"
                    font.pixelSize: 56
                    renderType: Text.NativeRendering
                    color: root.theme ? root.theme.primaryContainer : "#4a3b2e"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Nothing playing"
                    color: root.theme ? root.theme.m3onSurface : "#ece7e1"
                    font.family: root.theme ? root.theme.textFamily : "sans"
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    text: "Play something for it to show up here!"
                    color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                    font.family: root.theme ? root.theme.textFamily : "sans"
                    font.pixelSize: 15
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                }
            }
        }

        Item {
            id: lyricsPanel

            width: 280
            height: parent.height

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: 6

                Row {
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.theme ? root.theme.iconMusicNote : ""
                        font.family: root.theme ? root.theme.iconFamily : "monospace"
                        font.pixelSize: 18
                        renderType: Text.NativeRendering
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Lyrics"
                        color: root.theme ? root.theme.m3onSurface : "#ece7e1"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 19
                        font.weight: Font.Medium
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: root.theme
                        ? Qt.rgba(root.theme.outline.r, root.theme.outline.g, root.theme.outline.b, 0.18)
                        : "#333333"
                }
            }

            LyricList {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.topMargin: 40
                anchors.bottom: parent.bottom

                theme: root.theme
                lyrics: lyrics
                media: root.media
                position: root.media ? root.media.position : 0
                playing: root.media ? root.media.playing : false
            }
        }
    }

    function seekTo(frac) {
        if (!root.media || !root.media.lengthKnown)
            return;
        const f = Math.max(0, Math.min(1, frac));
        const sec = Math.round(f * root.media.length);
        root.run(["position", String(sec)]);
    }

    component RoundButton: Item {
        id: button

        property var theme
        property string glyph: ""
        property int size: 48
        property bool primary: false
        property bool tonal: false
        signal clicked()

        width: size
        height: size

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: button.primary
                ? (button.theme ? button.theme.primary : "#e5a887")
                : button.tonal
                    ? (button.theme ? button.theme.secondaryContainer : "#4a3b2e")
                    : hover.containsMouse
                        ? (button.theme ? button.theme.surfaceContainerHigh : "#302c28")
                        : (button.theme ? button.theme.surfaceContainer : "#262320")

            Behavior on color {
                ColorAnimation { duration: button.theme ? button.theme.durFast : 150 }
            }
        }

        Text {
            anchors.centerIn: parent
            text: button.glyph
            font.family: button.theme ? button.theme.iconFamily : "monospace"
            font.pixelSize: Math.round(button.size * 0.42)
            renderType: Text.NativeRendering
            color: button.primary
                ? (button.theme ? button.theme.m3onPrimary : "#1a1109")
                : button.tonal
                    ? (button.theme ? button.theme.m3onSecondaryContainer : "#f3e0d0")
                    : (button.theme ? button.theme.m3onSurface : "#ece7e1")
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }
}
