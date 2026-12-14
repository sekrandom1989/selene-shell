import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick.Effects

PanelWindow {
    id: root

    property var theme
    property var wallpapers
    property bool opened: false
    property var settings
    property bool pinned: false
    property int tab: 0

    signal closeRequested()
    signal tabRequested(int index)

    readonly property int pad: 16
    readonly property int tabsTop: 6
    readonly property int dashH: 374
    readonly property int dashPageW: 839
    readonly property int widePageW: 961

    readonly property var pageWidths: [dashPageW, widePageW, widePageW, widePageW, widePageW]
    readonly property int pageCount: 5
    readonly property real curW: pageWidths[Math.max(0, Math.min(tab, pageCount - 1))]
    readonly property real contentW: curW + pad * 2
    readonly property real contentH: tabsTop + tabs.implicitHeight + pad + dashH + pad

    readonly property var pageOffsets: [0, dashPageW, dashPageW + widePageW,
        dashPageW + widePageW * 2, dashPageW + widePageW * 3]

    function setTab(i) {
        const v = Math.max(0, Math.min(pageCount - 1, i));
        if (v !== root.tab)
            root.tabRequested(v);
    }

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }
    color: "transparent"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "selene-dashboard"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    property real offset: opened ? 0 : 1

    onOpenedChanged: {
        openAnim.stop();
        openAnim.duration = opened
            ? (theme ? theme.durEnter : 420)
            : (theme ? theme.durExit : 240);
        openAnim.easing.bezierCurve = opened
            ? (theme ? theme.easingEnter : [0.38, 1.21, 0.22, 1.0, 1, 1])
            : (theme ? theme.easingExit : [0.3, 0.0, 0.8, 0.15]);
        openAnim.to = opened ? 0 : 1;
        openAnim.start();
    }

    Component.onCompleted: offset = opened ? 0 : 1

    NumberAnimation {
        id: openAnim
        target: root
        property: "offset"
    }

    visible: opened || offset < 0.999

    Weather { id: wx }
    Sys {
        id: system
        active: root.opened
    }
    MediaInfo {
        id: mp
        active: root.opened
    }

    Timer {
        id: closeTimer
        interval: 300
        repeat: false
        onTriggered: {
            if (!root.pinned && root.offset < 0.02)
                root.closeRequested();
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        function insidePanel(x, y) {
            if (x <= (root.theme ? root.theme.barBand : 60))
                return true;
            if (y <= (root.theme ? root.theme.frameBorder + 6 : 16))
                return true;
            return x >= panel.x && x <= panel.x + panel.width
                && y >= panel.y && y <= panel.y + panel.height;
        }

        onPositionChanged: mouse => {
            if (insidePanel(mouse.x, mouse.y))
                closeTimer.stop();
            else if (root.opened && !root.pinned && root.offset < 0.02)
                closeTimer.restart();
        }
        onClicked: mouse => {
            if (!insidePanel(mouse.x, mouse.y))
                root.closeRequested();
        }
    }

    Item {
        id: panel

        width: root.contentW
        height: root.contentH
        x: Math.round((root.width - width) / 2)
        y: (root.theme ? root.theme.frameBorder + 6 : 16) - (height + 40) * root.offset
        opacity: 1 - Math.max(0, Math.min(1, (root.offset - 0.6) / 0.4))

        Behavior on width {
            NumberAnimation {
                duration: root.theme ? root.theme.durSpatial : 500
                easing.bezierCurve: root.theme ? root.theme.easingSpatial : [0.38, 1.21, 0.22, 1.0, 1, 1]
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: root.theme ? root.theme.durSpatial : 500
                easing.bezierCurve: root.theme ? root.theme.easingSpatial : [0.38, 1.21, 0.22, 1.0, 1, 1]
            }
        }

        Rectangle {
            id: panelBg

            anchors.fill: parent
            radius: 28
            color: root.theme ? root.theme.surface : "#171514"
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 1.0
                shadowVerticalOffset: 6
                shadowColor: "#000000"
                shadowOpacity: 0.6
            }

            Behavior on color {
                ColorAnimation {
                    duration: 300
                    easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                }
            }
        }

        DashboardTabs {
            id: tabs

            theme: root.theme
            x: root.pad
            y: root.tabsTop
            width: panel.width - root.pad * 2
            nonAnimWidth: root.curW
            currentIndex: root.tab
            tabs: [
                { "icon": root.theme.iconDashboard, "label": "Dashboard" },
                { "icon": root.theme.iconMedia, "label": "Media" },
                { "icon": root.theme.iconPerformance, "label": "Performance" },
                { "icon": root.theme.iconWeather, "label": "Weather" },
                { "icon": root.theme.iconWallpaper, "label": "Wallpapers" }
            ]
            onTabClicked: index => root.setTab(index)
            onTabStep: delta => root.setTab(root.tab + delta)
        }

        Item {
            id: viewport

            x: root.pad
            y: tabs.y + tabs.height + root.pad
            width: root.curW
            height: root.dashH
            clip: true

            Behavior on width {
                NumberAnimation {
                    duration: 500
                    easing.bezierCurve: [0.38, 1.21, 0.22, 1.0, 1, 1]
                }
            }

            Row {
                id: strip

                x: -root.pageOffsets[Math.max(0, Math.min(root.tab, root.pageCount - 1))]
                height: root.dashH

                Behavior on x {
                    NumberAnimation {
                        duration: 500
                        easing.bezierCurve: [0.38, 1.21, 0.22, 1.0, 1, 1]
                    }
                }

                DashPage {
                    id: dashPage
                    width: root.dashPageW
                    height: root.dashH
                    theme: root.theme
                    weather: wx
                    sys: system
                    media: mp
                    active: root.opened
                    use24h: root.settings ? root.settings.clock24h : false
                }

                MediaPage {
                    width: root.widePageW
                    height: root.dashH
                    theme: root.theme
                    media: mp
                    active: root.opened && root.tab === 1
                }

                PerformancePage {
                    width: root.widePageW
                    height: root.dashH
                    theme: root.theme
                    sys: system
                }

                WeatherPage {
                    width: root.widePageW
                    height: root.dashH
                    theme: root.theme
                    weather: wx
                }

                WallpapersPage {
                    width: root.widePageW
                    height: root.dashH
                    theme: root.theme
                    wallpapers: root.wallpapers
                }
            }
        }
    }
}
