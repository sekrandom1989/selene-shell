import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    property var theme
    property var notifications
    property var appIcons
    property bool open: false
    signal closeRequested()
    signal hoverChanged(bool hovered)

    readonly property var history: notifications ? notifications.history : []
    readonly property int count: history.length
    property var expandedApps: []

    readonly property var groups: {
        const out = [];
        let idx = -1;
        for (const n of history) {
            idx++;
            const name = (n.appName && n.appName.length) ? n.appName : "Notification";
            const key = name.toLowerCase();
            let g = null;
            for (const it of out) {
                if (it.key === key) {
                    g = it;
                    break;
                }
            }
            if (!g) {
                g = {
                    key: key,
                    appName: name,
                    appIcon: "",
                    items: [],
                    order: idx,
                    urgency: 1
                };
                out.push(g);
            }
            g.items.unshift(n);
            g.order = idx;
            if (!g.appIcon && n.appIcon && n.appIcon.length > 0)
                g.appIcon = n.appIcon;
            const u = n.urgency === undefined ? 1 : n.urgency;
            if (u > g.urgency)
                g.urgency = u;
        }
        out.sort((a, b) => b.order - a.order);
        return out;
    }

    function isExpanded(name) {
        return expandedApps.indexOf(name) !== -1;
    }

    function toggleExpanded(name) {
        expandedApps = isExpanded(name) ? expandedApps.filter(x => x !== name) : expandedApps.concat([name]);
    }

    property real prog: open ? 0 : 1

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
    }

    Component.onCompleted: prog = open ? 0 : 1

    NumberAnimation {
        id: slide
        target: root
        property: "prog"
    }

    visible: open || prog < 0.999
    color: "transparent"

    WlrLayershell.namespace: "selene-sidebar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        right: true
    }
    margins {
        top: 12
        bottom: 12
        right: 0
    }

    implicitWidth: 404
    mask: Region { item: card }

    onHistoryChanged: if (count === 0)
        expandedApps = []

    Rectangle {
        id: card

        width: 380
        height: parent.height
        x: 12 + root.prog * 404
        opacity: 1 - Math.max(0, Math.min(1, (root.prog - 0.7) / 0.3))
        radius: root.theme ? root.theme.roundingXL : 28
        color: root.theme ? root.theme.surfaceContainerLow : "#1d1b19"
        border.width: 1
        border.color: root.theme
            ? Qt.rgba(root.theme.outline.r, root.theme.outline.g, root.theme.outline.b, 0.14)
            : "transparent"

        HoverHandler {
            id: panelHover
            onHoveredChanged: root.hoverChanged(hovered)
        }

        Item {
            id: inner
            anchors.fill: parent
            anchors.margins: 16

            Item {
                id: header
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 24

                Text {
                    id: title
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    color: root.theme ? root.theme.outline : "#8f877e"
                    font.family: root.theme ? root.theme.fontFamily : "sans"
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }

                Rectangle {
                    id: countChip
                    visible: root.count > 0
                    anchors.left: title.right
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: countText.implicitWidth + 12
                    height: 18
                    radius: 9
                    color: root.theme ? root.theme.surfaceContainerHigh : "#302c28"

                    Text {
                        id: countText
                        anchors.centerIn: parent
                        text: root.count
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                }

                Rectangle {
                    id: clearBtn
                    visible: root.count > 0
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: clearText.implicitWidth + 22
                    height: 26
                    radius: 13
                    color: clearHover.containsMouse
                         ? (root.theme ? root.theme.surfaceContainerHigh : "#302c28")
                         : "transparent"

                    Text {
                        id: clearText
                        anchors.centerIn: parent
                        text: "Clear"
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: clearHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.notifications)
                            root.notifications.clearAll()
                    }
                }
            }

            Rectangle {
                id: dndRow
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: header.bottom
                anchors.topMargin: 10
                height: 42
                radius: root.theme ? root.theme.roundingM : 12
                color: root.theme ? root.theme.surfaceContainer : "#262320"

                Text {
                    id: dndIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.theme ? root.theme.iconBell : ""
                    color: (root.notifications && root.notifications.dnd)
                         ? (root.theme ? root.theme.primary : "#e5a887")
                         : (root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6")
                    font.family: root.theme ? root.theme.iconFamily : "monospace"
                    font.pixelSize: 17
                }

                Text {
                    anchors.left: dndIcon.right
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Do not disturb"
                    color: root.theme ? root.theme.m3onSurface : "#ece7e1"
                    font.family: root.theme ? root.theme.fontFamily : "sans"
                    font.pixelSize: 13
                }

                ToggleSwitch {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    theme: root.theme
                    checked: root.notifications ? root.notifications.dnd : false
                    onToggled: value => {
                        if (root.notifications)
                            root.notifications.dnd = value;
                    }
                }
            }

            Item {
                id: listArea
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: dndRow.bottom
                anchors.topMargin: 12
                anchors.bottom: parent.bottom

                ListView {
                    id: list
                    anchors.fill: parent
                    visible: root.count > 0
                    clip: true
                    spacing: 8
                    model: root.groups
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: GroupCard {}
                }

                Column {
                    anchors.centerIn: parent
                    width: parent.width
                    spacing: 10
                    visible: root.count === 0

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.theme ? root.theme.iconBell : ""
                        color: root.theme ? root.theme.outlineVariant : "#4a443e"
                        font.family: root.theme ? root.theme.iconFamily : "monospace"
                        font.pixelSize: 44
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "All up to date!"
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 17
                        font.weight: Font.Medium
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "No new notifications"
                        color: root.theme ? root.theme.outline : "#8f877e"
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 12
                    }
                }
            }
        }
    }

    component GroupCard: Rectangle {
        id: card
        required property var modelData
        readonly property var items: modelData.items
        readonly property bool expanded: root.isExpanded(modelData.key)
        readonly property bool critical: modelData.urgency === 2

        width: ListView.view ? ListView.view.width : 0
        height: body.implicitHeight + 20
        radius: root.theme ? root.theme.roundingL : 16
        color: card.critical
             ? (root.theme ? Qt.rgba(root.theme.error.r, root.theme.error.g, root.theme.error.b, 0.12) : "#3a2320")
             : (root.theme ? root.theme.surfaceContainer : "#262320")
        clip: true

        Behavior on height {
            NumberAnimation {
                duration: root.theme ? root.theme.durDefault : 200
                easing.bezierCurve: root.theme ? root.theme.easingSpatialFast : [0.42, 1.67, 0.21, 0.9, 1, 1]
            }
        }

        Column {
            id: body
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            spacing: 0

            Item {
                id: groupHeader
                width: parent.width
                height: 34

                Rectangle {
                    id: badge
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: 15
                    color: card.critical
                         ? (root.theme ? root.theme.errorContainer : "#5c1a12")
                         : (root.theme ? root.theme.secondaryContainer : "#4a3b2e")

                    Image {
                        id: appIconImg
                        anchors.centerIn: parent
                        width: Math.round(parent.width * 0.6)
                        height: width
                        sourceSize.width: 64
                        sourceSize.height: 64
                        asynchronous: true
                        source: {
                            if (card.modelData.appIcon && card.modelData.appIcon.length > 0)
                                return Quickshell.iconPath(card.modelData.appIcon, true);
                            return root.appIcons ? root.appIcons.iconFor(card.modelData.appName) : "";
                        }
                        visible: status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !appIconImg.visible
                        text: root.theme ? root.theme.iconBell : ""
                        color: card.critical
                             ? (root.theme ? root.theme.m3onErrorContainer : "#ffdad3")
                             : (root.theme ? root.theme.m3onSecondaryContainer : "#f3e0d0")
                        font.family: root.theme ? root.theme.iconFamily : "monospace"
                        font.pixelSize: 15
                    }
                }

                Text {
                    id: appNameText
                    anchors.left: badge.right
                    anchors.leftMargin: 10
                    anchors.right: countBadge.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.modelData.appName
                    elide: Text.ElideRight
                    color: card.critical
                         ? (root.theme ? root.theme.error : "#ffb4a8")
                         : (root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6")
                    font.family: root.theme ? root.theme.fontFamily : "sans"
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }

                Rectangle {
                    id: countBadge
                    visible: card.items.length > 1
                    anchors.right: chevron.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: groupCount.implicitWidth + 12
                    height: 18
                    radius: 9
                    color: root.theme ? root.theme.surfaceContainerHighest : "#3a3531"

                    Text {
                        id: groupCount
                        anchors.centerIn: parent
                        text: card.items.length
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                }

                Text {
                    id: chevron
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: card.items.length > 1
                    text: root.theme ? root.theme.iconChevronRight : ""
                    color: root.theme ? root.theme.outline : "#8f877e"
                    font.family: root.theme ? root.theme.iconFamily : "monospace"
                    font.pixelSize: 16
                    rotation: card.expanded ? 90 : 0
                    Behavior on rotation {
                        NumberAnimation {
                            duration: root.theme ? root.theme.durDefault : 200
                            easing.bezierCurve: root.theme ? root.theme.easingSpatialFast : [0.42, 1.67, 0.21, 0.9, 1, 1]
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: card.items.length > 1
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.toggleExpanded(card.modelData.key)
                }
            }

            Repeater {
                model: card.expanded ? card.items : card.items.slice(0, 1)

                Item {
                    id: notifRow
                    required property var modelData
                    width: body.width
                    height: textCol.implicitHeight + 10

                    Column {
                        id: textCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.rightMargin: 26
                        anchors.top: parent.top
                        anchors.topMargin: 4
                        spacing: 2

                        Text {
                            width: parent.width
                            text: notifRow.modelData.summary || ""
                            elide: Text.ElideRight
                            maximumLineCount: 2
                            wrapMode: Text.Wrap
                            color: card.critical
                                 ? (root.theme ? root.theme.m3onErrorContainer : "#ffdad3")
                                 : (root.theme ? root.theme.m3onSurface : "#ece7e1")
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 14
                            font.weight: Font.Medium
                        }

                        Text {
                            width: parent.width
                            visible: text.length > 0
                            text: notifRow.modelData.body || ""
                            textFormat: Text.StyledText
                            wrapMode: Text.Wrap
                            maximumLineCount: card.expanded ? 8 : 2
                            elide: Text.ElideRight
                            color: card.critical
                                 ? (root.theme ? Qt.rgba(root.theme.m3onErrorContainer.r, root.theme.m3onErrorContainer.g, root.theme.m3onErrorContainer.b, 0.8) : "#ffdad3")
                                 : (root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6")
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 12
                        }
                    }

                    Rectangle {
                        id: rowClose
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.topMargin: 2
                        width: 20
                        height: 20
                        radius: 10
                        opacity: rowHover.containsMouse ? 1 : 0
                        color: rowHover.containsMouse
                             ? (root.theme ? root.theme.surfaceContainerHighest : "#3a3531")
                             : "transparent"
                        Behavior on opacity { NumberAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: "\u00d7"
                            color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 14
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.notifications)
                                root.notifications.dismiss(notifRow.modelData)
                        }
                    }

                    MouseArea {
                        id: rowHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }
                }
            }
        }
    }

}
