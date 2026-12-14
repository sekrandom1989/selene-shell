import QtQuick

Item {
    id: root

    property var theme
    property int currentIndex: 0
    property var tabs: []
    property real nonAnimWidth: width

    signal tabClicked(int index)
    signal tabStep(int delta)

    readonly property int indicatorSpacing: 5
    readonly property int barHeight: 40
    readonly property int tabWidth: tabs.length > 0 ? nonAnimWidth / tabs.length : 0

    implicitHeight: indicatorSpacing + barHeight + indicatorSpacing + 3 + 1

    TextMetrics {
        id: labelMetrics
        font: Qt.font({
            family: root.theme ? root.theme.textFamily : "sans",
            pixelSize: 16,
            weight: Font.Normal
        })
        text: root.tabs.length > root.currentIndex ? (root.tabs[root.currentIndex].label || "") : ""
    }

    readonly property real indicatorWidth: Math.max(24, labelMetrics.advanceWidth)

    Row {
        id: bar

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: root.indicatorSpacing
        height: root.barHeight

        Repeater {
            model: root.tabs

            delegate: Item {
                id: tabItem

                required property int index
                required property var modelData

                readonly property bool current: root.currentIndex === index

                width: root.tabWidth
                height: bar.height

                StateLayer {
                    id: stateLayer

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.height + root.indicatorSpacing * 2
                    radius: pressed ? (root.theme ? root.theme.roundingM : 12) : height / 2
                    color: tabItem.current ? (root.theme ? root.theme.primary : "#ffffff")
                                          : (root.theme ? root.theme.m3onSurface : "#ffffff")
                    onClicked: root.tabClicked(tabItem.index)
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tabItem.modelData.icon
                        font.family: root.theme ? root.theme.iconFamily : "sans"
                        font.pixelSize: 24
                        renderType: Text.NativeRendering
                        color: tabItem.current ? root.theme.primary : root.theme.m3onSurfaceVariant

                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                                easing.bezierCurve: [0.34, 0.8, 0.34, 1.0, 1, 1]
                            }
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tabItem.modelData.label
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 16
                        color: tabItem.current ? root.theme.primary : root.theme.m3onSurfaceVariant

                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                                easing.bezierCurve: [0.34, 0.8, 0.34, 1.0, 1, 1]
                            }
                        }
                    }
                }

                WheelHandler {
                    onWheel: event => {
                        root.tabStep(event.angleDelta.y < 0 ? 1 : -1);
                        event.accepted = true;
                    }
                }
            }
        }
    }

    Item {
        id: indicator

        anchors.top: bar.bottom
        anchors.topMargin: root.indicatorSpacing

        x: root.tabWidth * root.currentIndex + (root.tabWidth - width) / 2
        width: root.indicatorWidth
        height: 3
        clip: true

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: parent.height * 2
            radius: height / 2
            color: root.theme ? root.theme.primary : "#ffffff"
        }

        Behavior on x {
            NumberAnimation {
                duration: 500
                easing.bezierCurve: [0.38, 1.21, 0.22, 1.0, 1, 1]
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: 500
                easing.bezierCurve: [0.38, 1.21, 0.22, 1.0, 1, 1]
            }
        }
    }

    Rectangle {
        anchors.top: indicator.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 1
        color: root.theme ? root.theme.outlineVariant : "#4a443e"
    }
}
