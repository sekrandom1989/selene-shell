import QtQuick
import QtQuick.Effects

Item {
    id: root

    property var theme
    property var wallpapers

    implicitWidth: 961
    implicitHeight: 374

    readonly property int itemWidth: 284
    readonly property int itemHeight: 250
    readonly property int thumbWidth: 260
    readonly property int thumbHeight: 146

    function randomWallpaper() {
        const list = root.wallpapers ? root.wallpapers.items : [];
        const n = list.length;
        if (n === 0)
            return;
        let i = Math.floor(Math.random() * n);
        if (n > 1 && list[i].path === root.wallpapers.current)
            i = (i + 1) % n;
        view.currentIndex = i;
        root.wallpapers.setWallpaper(list[i].path);
    }

    Rectangle {
        anchors.fill: parent
        radius: 28
        color: root.theme.surfaceContainer
    }

    Text {
        x: 28
        y: 20
        text: "Wallpapers"
        font.family: root.theme.textFamily
        font.pixelSize: 22
        font.weight: Font.Medium
        color: root.theme.primary
    }

    Text {
        x: 28
        y: 48
        width: parent.width - 120
        text: {
            const w = root.wallpapers;
            if (!w || w.items.length === 0)
                return "Loading wallpapers…";
            const cur = w.items.find(i => i.path === w.current);
            return w.items.length + " wallpapers" + (cur ? " · " + cur.name : "");
        }
        font.family: root.theme.textFamily
        font.pixelSize: 14
        color: root.theme.m3onSurfaceVariant
        elide: Text.ElideRight
    }

    Item {
        x: parent.width - 68
        y: 18
        width: 40
        height: 40

        Rectangle {
            anchors.fill: parent
            radius: 20
            color: root.theme.secondaryContainer
        }
        StateLayer {
            anchors.fill: parent
            radius: 20
            color: root.theme.m3onSecondaryContainer
            onClicked: root.randomWallpaper()
        }
        Text {
            anchors.centerIn: parent
            text: root.theme.iconShuffle
            font.family: root.theme.iconFamily
            font.pixelSize: 20
            renderType: Text.NativeRendering
            color: root.theme.m3onSecondaryContainer
        }
    }

    PathView {
        id: view

        anchors.top: parent.top
        anchors.topMargin: 78
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.itemWidth * 3
        height: parent.height - 84

        model: root.wallpapers ? root.wallpapers.items : []
        delegate: wallpaperCard
        pathItemCount: 3
        cacheItemCount: 4
        snapMode: PathView.SnapToItem
        preferredHighlightBegin: 0.5
        preferredHighlightEnd: 0.5
        highlightRangeMode: PathView.StrictlyEnforceRange

        path: Path {
            startY: view.height / 2

            PathAttribute { name: "z"; value: 0 }
            PathLine {
                x: view.width / 2
                relativeY: 0
            }
            PathAttribute { name: "z"; value: 1 }
            PathLine {
                x: view.width
                relativeY: 0
            }
        }

        WheelHandler {
            onWheel: event => {
                if (event.angleDelta.y > 0)
                    view.decrementCurrentIndex();
                else if (event.angleDelta.y < 0)
                    view.incrementCurrentIndex();
                event.accepted = true;
            }
        }

        Connections {
            target: root.wallpapers

            function onItemsChanged() {
                const i = root.wallpapers.indexOfCurrent();
                if (i >= 0)
                    view.currentIndex = i;
            }
        }
    }

    Component {
        id: wallpaperCard

        Item {
            id: card

            required property var modelData

            readonly property bool current: root.wallpapers && modelData.path === root.wallpapers.current
            readonly property bool isCurrent: PathView.isCurrentItem

            width: root.itemWidth
            height: root.itemHeight
            scale: isCurrent ? 1 : PathView.onPath ? 0.82 : 0
            opacity: PathView.onPath ? 1 : 0
            z: PathView.z !== undefined ? PathView.z : 0

            Behavior on scale {
                NumberAnimation {
                    duration: 500
                    easing.bezierCurve: [0.38, 1.21, 0.22, 1.0, 1, 1]
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.bezierCurve: [0.34, 0.8, 0.34, 1.0, 1, 1]
                }
            }

            StateLayer {
                anchors.fill: parent
                radius: 24
                color: root.theme.m3onSurface
                onClicked: root.wallpapers.setWallpaper(card.modelData.path)
            }

            Item {
                id: thumbWrap

                anchors.horizontalCenter: parent.horizontalCenter
                y: 20
                width: root.thumbWidth
                height: root.thumbHeight

                Rectangle {
                    id: thumbMask

                    anchors.fill: parent
                    radius: 20
                    color: "white"
                    visible: false
                    layer.enabled: true
                }

                Image {
                    id: thumb

                    anchors.fill: parent
                    source: card.modelData.thumb
                        ? "file://" + encodeURI(card.modelData.thumb)
                        : "file://" + encodeURI(card.modelData.path)
                    sourceSize.width: root.thumbWidth * 2
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: thumbMask
                        shadowEnabled: card.isCurrent
                        shadowBlur: 1.0
                        shadowVerticalOffset: 6
                        shadowColor: "#000000"
                        shadowOpacity: 0.55
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 20
                    color: root.theme.surfaceContainerHigh
                    visible: thumb.status !== Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: thumb.status !== Image.Ready
                    text: root.theme.iconWallpaper
                    font.family: root.theme.iconFamily
                    font.pixelSize: 40
                    renderType: Text.NativeRendering
                    color: root.theme.outline
                }

                Item {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    width: 26
                    height: 26
                    visible: card.current
                    opacity: card.current ? 1 : 0

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: root.theme.primary
                    }
                    Text {
                        anchors.centerIn: parent
                        text: root.theme.iconCheck
                        font.family: root.theme.iconFamily
                        font.pixelSize: 16
                        renderType: Text.NativeRendering
                        color: root.theme.m3onPrimary
                    }
                }
            }

            Text {
                anchors.top: thumbWrap.bottom
                anchors.topMargin: 10
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.thumbWidth - 16
                horizontalAlignment: Text.AlignHCenter
                text: card.modelData.name
                font.family: root.theme.textFamily
                font.pixelSize: 15
                font.weight: card.isCurrent ? Font.Medium : Font.Normal
                elide: Text.ElideMiddle
                color: card.isCurrent ? root.theme.m3onSurface : root.theme.m3onSurfaceVariant
            }
        }
    }
}
