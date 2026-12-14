import QtQuick

Item {
    id: root
    property var theme
    property var niri
    property string outputName

    readonly property var list: (niri && outputName) ? niri.workspacesFor(outputName) : []
    readonly property int slotSize: 32
    readonly property int slotSpacing: 4
    readonly property int pad: 4
    readonly property int shown: 5

    readonly property int activeIndex: {
        for (let i = 0; i < list.length; i++)
            if (list[i].is_active || list[i].is_focused)
                return i;
        return 0;
    }

    readonly property var slots: {
        const n = list.length;
        if (n <= shown)
            return list;
        const end = Math.min(n, Math.max(shown, activeIndex + 1));
        return list.slice(end - shown, end);
    }

    readonly property int activeSlot: {
        for (let i = 0; i < slots.length; i++)
            if (slots[i].is_active || slots[i].is_focused)
                return i;
        return 0;
    }
    readonly property bool hasActive: slots.length > 0 && activeSlot >= 0

    readonly property color ink: theme ? theme.m3onSurface : "#ffffff"
    readonly property color dim: theme ? theme.outlineVariant : "#4a443e"
    readonly property int durSpatial: theme ? theme.durSpatial : 500
    readonly property var spatial: [0.38, 1.21, 0.22, 1.0]

    implicitWidth: theme ? theme.barInner : 40
    implicitHeight: slots.length * slotSize + Math.max(0, slots.length - 1) * slotSpacing + 2 * pad

    Behavior on implicitHeight {
        NumberAnimation { duration: durSpatial; easing.bezierCurve: root.spatial }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.theme ? root.theme.surfaceContainer : "#262320"
        Behavior on color { ColorAnimation { duration: 300 } }
    }

    Rectangle {
        visible: root.hasActive
        x: root.pad
        y: root.pad + root.activeSlot * (root.slotSize + root.slotSpacing)
        width: root.slotSize
        height: root.slotSize
        radius: width / 2
        color: root.theme ? root.theme.primary : "#e5a887"

        Behavior on y {
            NumberAnimation { duration: root.durSpatial; easing.bezierCurve: root.spatial }
        }
        Behavior on color { ColorAnimation { duration: 300 } }
    }

    Column {
        x: root.pad
        y: root.pad
        spacing: root.slotSpacing

        Repeater {
            model: root.slots

            delegate: Item {
                id: slot
                required property var modelData
                required property int index

                readonly property bool active: root.hasActive && root.activeSlot === index
                readonly property bool occupied: modelData.active_window_id !== null
                                                 && modelData.active_window_id !== undefined
                readonly property bool urgent: modelData.is_urgent === true

                width: root.slotSize
                height: root.slotSize

                Rectangle {
                    id: shape
                    anchors.centerIn: parent
                    width: slot.active ? 0 : (slot.occupied ? 11 : 7)
                    height: width
                    radius: slot.occupied ? 3 : height / 2
                    color: slot.urgent ? (root.theme ? root.theme.error : "#ffb4a8")
                         : slot.occupied ? root.ink
                         : (hover.containsMouse ? root.ink : root.dim)
                    opacity: slot.active ? 0 : 1

                    Behavior on width {
                        NumberAnimation { duration: root.durSpatial; easing.bezierCurve: root.spatial }
                    }
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    Behavior on color { ColorAnimation { duration: 200 } }
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton
                    onClicked: root.niri.focusWorkspace(slot.modelData.idx)
                    onWheel: wheel => {
                        root.niri.focusWorkspaceRelative(wheel.angleDelta.y > 0 ? -1 : 1);
                        wheel.accepted = true;
                    }
                }
            }
        }
    }
}
