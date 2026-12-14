import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick.Effects

PanelWindow {
    id: root
    property var theme
    property bool open: false
    signal closeRequested()

    property var apps: []
    property var filtered: []
    property int selected: 0
    property string query: ""

    readonly property int pad: theme ? theme.paddingL : 16
    readonly property int itemWidth: 600
    readonly property int itemHeight: 57
    readonly property int spacing: theme ? theme.paddingS : 8
    readonly property int maxShown: 7
    readonly property int searchHeight: 46
    readonly property int listHeight: {
        const n = Math.max(1, Math.min(root.maxShown, root.filtered.length));
        return (root.itemHeight + root.spacing) * n - root.spacing;
    }

    property real offsetScale: open ? 0 : 1

    visible: offsetScale < 0.999
    color: "transparent"

    WlrLayershell.namespace: "selene-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        bottom: true
        left: true
    }
    margins {
        bottom: (theme ? theme.borderThickness : 10) + Math.round((-implicitHeight - 5) * offsetScale)
        left: Math.round(((screen ? screen.width : 1366) - implicitWidth) / 2)
    }

    implicitWidth: itemWidth + pad * 2
    implicitHeight: searchHeight + pad * 2 + listHeight

    NumberAnimation {
        id: slide
        target: root
        property: "offsetScale"
    }

    onOpenChanged: {
        slide.stop();
        slide.duration = open
            ? (theme ? theme.durEnter : 420)
            : (theme ? theme.durExit : 240);
        slide.easing.bezierCurve = open
            ? (theme ? theme.easingEnter : [0.38, 1.21, 0.22, 1.0, 1, 1])
            : (theme ? theme.easingExit : [0.3, 0.0, 0.8, 0.15]);
        slide.to = open ? 0 : 1;
        slide.start();

        if (!open) {
            searchField.text = "";
            return;
        }
        query = "";
        selected = 0;
        searchField.text = "";
        refresh();
        Qt.callLater(() => searchField.forceActiveFocus());
    }

    function appIcon(name) {
        const fallback = Quickshell.iconPath("application-x-executable", true);
        if (!name)
            return fallback;
        const path = Quickshell.iconPath(name, true);
        return path.length > 0 ? path : fallback;
    }

    function refresh() {
        if (!scan.running)
            scan.running = true;
        else
            scan.queued = true;
    }

    function filter() {
        const q = query.trim().toLowerCase();
        root.filtered = q.length === 0
            ? root.apps
            : root.apps.filter(a => a.name.toLowerCase().indexOf(q) !== -1
                                 || a.id.toLowerCase().indexOf(q) !== -1
                                 || (a.comment || "").toLowerCase().indexOf(q) !== -1);
        root.selected = 0;
        list.currentIndex = 0;
        list.positionViewAtIndex(0, ListView.Beginning);
    }

    function select(index) {
        if (root.filtered.length === 0)
            return;
        root.selected = Math.max(0, Math.min(root.filtered.length - 1, index));
        list.currentIndex = root.selected;
        list.positionViewAtIndex(root.selected, ListView.Contain);
    }

    function move(delta) {
        root.select(root.selected + delta);
    }

    function launch(index) {
        if (index < 0 || index >= root.filtered.length)
            return;
        Quickshell.execDetached(["gtk-launch", root.filtered[index].id]);
        root.closeRequested();
    }

    Rectangle {
        anchors.fill: parent
        radius: root.theme ? root.theme.roundingXL : 28
        color: root.theme ? root.theme.surfaceContainer : "#1e1c1b"
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 0.9
            shadowVerticalOffset: 8
            shadowColor: "#000000"
            shadowOpacity: 0.55
        }
        opacity: 1 - root.offsetScale
        Behavior on opacity {
            NumberAnimation {
                duration: root.theme ? root.theme.durDefault : 200
                easing.bezierCurve: root.theme ? root.theme.easingEffects : [0.34, 0.8, 0.34, 1]
            }
        }

        ListView {
            id: list
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: search.top
            anchors.leftMargin: root.pad
            anchors.rightMargin: root.pad
            anchors.bottomMargin: root.pad
            height: root.listHeight
            clip: true
            model: root.filtered
            spacing: root.spacing
            boundsBehavior: Flickable.StopAtBounds
            preferredHighlightBegin: 0
            preferredHighlightEnd: height
            highlightRangeMode: ListView.ApplyRange
            highlightFollowsCurrentItem: false

            highlight: Rectangle {
                y: list.currentItem ? list.currentItem.y : 0
                width: list.width
                height: root.itemHeight
                radius: root.theme ? root.theme.roundingL : 16
                color: root.theme
                       ? Qt.rgba(root.theme.m3onSurface.r, root.theme.m3onSurface.g, root.theme.m3onSurface.b, 0.08)
                       : "#ffffff"
                Behavior on y {
                    NumberAnimation {
                        duration: root.theme ? root.theme.durSpatialFast : 220
                        easing.bezierCurve: root.theme ? root.theme.easingSpatialFast : [0.42, 1.67, 0.21, 0.9, 1, 1]
                    }
                }
            }

            delegate: Item {
                id: row
                required property var modelData
                required property int index
                width: list.width
                height: root.itemHeight

                Rectangle {
                    anchors.fill: parent
                    radius: root.theme ? root.theme.roundingL : 16
                    color: root.theme ? root.theme.m3onSurface : "#ffffff"
                    opacity: rowHover.containsMouse && row.index !== root.selected
                             ? (root.theme ? root.theme.hoverOpacity : 0.08) : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 120 }
                    }
                }

                Image {
                    id: appIcon
                    anchors.left: parent.left
                    anchors.leftMargin: root.theme ? root.theme.paddingM : 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(parent.height * 0.7)
                    height: width
                    sourceSize.width: width * 2
                    sourceSize.height: width * 2
                    source: root.appIcon(row.modelData.icon)
                    visible: status === Image.Ready
                    asynchronous: true
                }

                Column {
                    anchors.left: appIcon.visible ? appIcon.right : parent.left
                    anchors.leftMargin: 14
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        width: parent.width
                        text: row.modelData.name
                        elide: Text.ElideRight
                        color: root.theme ? root.theme.m3onSurface : "#ffffff"
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 15
                        font.weight: Font.Medium
                    }

                    Text {
                        width: parent.width
                        text: row.modelData.comment || row.modelData.name
                        elide: Text.ElideRight
                        color: root.theme ? root.theme.outline : "#999999"
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 12
                    }
                }

                MouseArea {
                    id: rowHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.select(row.index);
                        root.launch(row.index);
                    }
                }
            }
        }

        Text {
            anchors.centerIn: list
            visible: root.filtered.length === 0
            text: "No results"
            color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: root.theme ? root.theme.textBody : 16
        }

        Rectangle {
            id: search
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: root.pad
            anchors.rightMargin: root.pad
            anchors.bottomMargin: Math.max(0, root.pad - (root.theme ? root.theme.borderThickness : 10))
            height: root.searchHeight
            radius: height / 2
            color: root.theme ? root.theme.surfaceContainerHigh : "#302c28"

            Text {
                id: searchIcon
                anchors.left: parent.left
                anchors.leftMargin: root.pad
                anchors.verticalCenter: parent.verticalCenter
                text: root.theme ? root.theme.iconSearch : ""
                color: root.theme ? root.theme.m3onSurfaceVariant : "#cccccc"
                font.family: root.theme ? root.theme.iconFamily : "monospace"
                font.pixelSize: 18
            }

            TextInput {
                id: searchField
                anchors.left: searchIcon.right
                anchors.leftMargin: root.theme ? root.theme.paddingM : 12
                anchors.right: clearBtn.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                color: root.theme ? root.theme.m3onSurface : "#ffffff"
                selectionColor: root.theme ? root.theme.primary : "#ffffff"
                selectedTextColor: root.theme ? root.theme.m3onPrimary : "#000000"
                font.family: root.theme ? root.theme.fontFamily : "sans"
                font.pixelSize: 17
                focus: root.open
                Keys.priority: Keys.BeforeItem
                onTextChanged: {
                    root.query = text;
                    root.filter();
                }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Up) {
                        root.move(-1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Down) {
                        root.move(1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageUp) {
                        root.move(-root.maxShown);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageDown) {
                        root.move(root.maxShown);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Home) {
                        root.select(0);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_End) {
                        root.select(root.filtered.length - 1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                        root.move((event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier)) ? -1 : 1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.launch(root.selected);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape) {
                        root.closeRequested();
                        event.accepted = true;
                    } else if ((event.modifiers & Qt.ControlModifier)
                               && (event.key === Qt.Key_J || event.key === Qt.Key_N)) {
                        root.move(1);
                        event.accepted = true;
                    } else if ((event.modifiers & Qt.ControlModifier)
                               && (event.key === Qt.Key_K || event.key === Qt.Key_P)) {
                        root.move(-1);
                        event.accepted = true;
                    }
                }

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: searchField.text.length === 0
                    text: "Search apps…"
                    color: root.theme ? root.theme.m3onSurfaceVariant : "#999999"
                    font.family: root.theme ? root.theme.fontFamily : "sans"
                    font.pixelSize: 17
                }
            }

            Rectangle {
                id: clearBtn
                anchors.right: parent.right
                anchors.rightMargin: root.theme ? root.theme.paddingM : 12
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28
                radius: 14
                visible: searchField.text.length > 0
                color: clearHover.containsMouse
                     ? (root.theme ? root.theme.surfaceContainerHighest : "#3a3836")
                     : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "×"
                    color: root.theme ? root.theme.m3onSurfaceVariant : "#cccccc"
                    font.family: root.theme ? root.theme.fontFamily : "sans"
                    font.pixelSize: 18
                }

                MouseArea {
                    id: clearHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        searchField.text = "";
                        searchField.forceActiveFocus();
                    }
                }
            }
        }
    }

    Process {
        id: scan
        property bool queued: false
        command: ["python3", Quickshell.shellPath("scripts/list-apps.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.apps = JSON.parse(text);
                } catch (e) {
                    console.log("launcher: failed to read app list:", e);
                    root.apps = [];
                }
                root.filter();
                if (scan.queued) {
                    scan.queued = false;
                    scan.running = true;
                }
            }
        }
    }

    Component.onCompleted: {
        offsetScale = open ? 0 : 1;
        scan.running = true;
    }
}
