import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var theme
    property var wallpapers
    property bool active: false

    readonly property string font: root.theme ? root.theme.fontFamily : "sans"
    readonly property string monoFont: root.theme ? root.theme.monoFamily : "monospace"
    readonly property color labelColor: root.theme ? root.theme.m3onSurface : "#ffffff"
    readonly property color mutedColor: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
    readonly property color fieldColor: root.theme ? root.theme.surfaceContainerLow : "#242220"
    readonly property color cardColor: root.theme ? root.theme.surfaceContainerHigh : "#2a2826"
    readonly property string wallpaper: root.wallpapers ? root.wallpapers.current : ""

    readonly property var scaleValues: [1, 1.25, 1.5, 1.75, 2]
    readonly property var transforms: [
        { value: "normal", label: "0°" },
        { value: "90", label: "90°" },
        { value: "180", label: "180°" },
        { value: "270", label: "270°" }
    ]

    property var outputs: []
    property string selectedName: ""
    property string draftRes: ""
    property string draftMode: ""
    property real draftScale: 1
    property string draftTransform: "normal"
    property string status: ""

    function hzLabel(hz) {
        const value = hz / 1000;
        return (Math.abs(value - Math.round(value)) < 0.01 ? String(Math.round(value)) : value.toFixed(2)) + " Hz";
    }

    function currentOutput(): var {
        for (const o of root.outputs)
            if (o.name === root.selectedName)
                return o;
        return root.outputs.length > 0 ? root.outputs[0] : null;
    }

    function modesFor(res): var {
        const o = root.currentOutput();
        if (!o)
            return [];
        for (const r of o.resolutions)
            if (r.key === res)
                return r.modes;
        return [];
    }

    function seed() {
        const o = root.currentOutput();
        if (!o)
            return;
        root.selectedName = o.name;
        root.draftRes = o.res;
        root.draftMode = o.mode;
        root.draftScale = o.scale;
        root.draftTransform = o.transform;
    }

    function selectOutput(name) {
        root.selectedName = name;
        root.status = "";
        root.seed();
    }

    function chooseRes(key) {
        root.draftRes = key;
        const modes = root.modesFor(key);
        for (const m of modes) {
            if (m.mode === root.draftMode)
                return;
        }
        if (modes.length > 0)
            root.draftMode = modes[0].mode;
    }

    function hasChanges(): bool {
        const o = root.currentOutput();
        if (!o)
            return false;
        return o.mode !== root.draftMode || Math.abs(o.scale - root.draftScale) > 0.001
            || o.transform !== root.draftTransform;
    }

    function applyOutput() {
        const o = root.currentOutput();
        if (!o)
            return;
        root.status = "Applying to " + o.name + "…";
        applyProc.command = ["python3", Quickshell.shellPath("scripts/niri-config.py"),
                             "--output", o.name,
                             "--output-mode", root.draftMode,
                             "--output-scale", String(root.draftScale),
                             "--output-transform", root.draftTransform,
                             "--reload"];
        applyProc.running = true;
    }

    onActiveChanged: if (active) {
        outputsProc.running = true;
    }

    Process {
        id: outputsProc
        command: ["niri", "msg", "--json", "outputs"]
        stdout: StdioCollector {
            onStreamFinished: root.parseOutputs(text)
        }
    }

    Process {
        id: applyProc
        onExited: code => {
            root.status = code === 0
                ? "Applied to " + root.selectedName
                : "niri rejected the change, config left as it was";
            refresh.start();
        }
    }

    Timer {
        id: refresh
        interval: 800
        repeat: false
        onTriggered: outputsProc.running = true
    }

    function parseOutputs(text) {
        let data;
        try {
            data = JSON.parse(text);
        } catch (e) {
            return;
        }
        const list = [];
        for (const name in data) {
            const o = data[name];
            if (!o.modes || o.modes.length === 0)
                continue;
            const resolutions = [];
            const index = {};
            for (const m of o.modes) {
                const key = m.width + "x" + m.height;
                if (index[key] === undefined) {
                    index[key] = resolutions.length;
                    resolutions.push({ key: key, label: m.width + " × " + m.height, modes: [] });
                }
                resolutions[index[key]].modes.push({
                    mode: key + "@" + (m.refresh_rate / 1000).toFixed(3),
                    label: root.hzLabel(m.refresh_rate)
                });
            }
            const cur = (o.current_mode !== undefined && o.modes[o.current_mode]) ? o.modes[o.current_mode] : o.modes[0];
            const key = cur.width + "x" + cur.height;
            const logical = o.logical || { scale: 1, transform: "Normal" };
            const physical = o.physical_size || [0, 0];
            list.push({
                name: name,
                x: logical.x,
                model: ((o.make || "") + " " + (o.model || "")).trim(),
                resolutions: resolutions,
                res: key,
                mode: key + "@" + (cur.refresh_rate / 1000).toFixed(3),
                width: cur.width,
                height: cur.height,
                aspect: cur.width / cur.height,
                physical: physical[0] > 0 ? (physical[0] / 25.4).toFixed(1) + "″" : "",
                hz: root.hzLabel(cur.refresh_rate),
                scale: logical.scale,
                transform: String(logical.transform || "normal").toLowerCase(),
                summary: cur.width + " × " + cur.height + " · " + root.hzLabel(cur.refresh_rate)
                    + " · " + Math.round(logical.scale * 100) + "%"
            });
        }
        list.sort((a, b) => {
            if (a.x !== b.x)
                return a.x - b.x;
            return a.name < b.name ? -1 : 1;
        });
        root.outputs = list;
        const keep = list.some(o => o.name === root.selectedName);
        if (!keep || root.draftMode.length === 0) {
            root.selectedName = list.length > 0 ? list[0].name : "";
            root.seed();
        }
    }

    Flickable {
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: pageCol.implicitHeight + 4

    Column {
        id: pageCol
        width: parent.width - 8
        spacing: 10

        Text {
            text: "Display"
            color: root.labelColor
            font.family: root.font
            font.pixelSize: 26
            font.weight: Font.Medium
        }

        Text {
            text: "Resolution, refresh rate, scale and rotation for every monitor"
            color: root.mutedColor
            font.family: root.font
            font.pixelSize: root.theme ? root.theme.textS : 13
        }

        Row {
            id: monitorRow
            spacing: 12

            Repeater {
                model: root.outputs

                Item {
                    id: monitorCard
                    required property var modelData
                    width: Math.min(190, Math.round((pageCol.width - 12 * Math.max(0, root.outputs.length - 1)) / Math.max(1, root.outputs.length)))
                    height: 112

                    Rectangle {
                        id: shellBox
                        anchors.fill: parent
                        radius: 16
                        color: monitorCard.modelData.name === root.selectedName
                            ? (root.theme ? root.theme.surfaceContainerHighest : "#3a3836")
                            : root.fieldColor
                        border.width: monitorCard.modelData.name === root.selectedName ? 2 : 1
                        border.color: monitorCard.modelData.name === root.selectedName
                            ? (root.theme ? root.theme.primary : "#ffffff")
                            : (root.theme ? Qt.rgba(root.theme.outline.r, root.theme.outline.g, root.theme.outline.b, 0.25) : "transparent")

                        Item {
                            id: screen
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 10
                            width: Math.min(148, Math.round(54 * monitorCard.modelData.aspect))
                            height: Math.round(width / monitorCard.modelData.aspect)
                            clip: true

                            Rectangle {
                                anchors.fill: parent
                                radius: 5
                                color: root.theme ? root.theme.surfaceContainerLowest : "#141312"
                            }

                            Image {
                                anchors.fill: parent
                                source: root.wallpaper
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                visible: root.wallpaper.length > 0
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: 5
                                color: root.theme
                                    ? Qt.rgba(root.theme.surface.r, root.theme.surface.g, root.theme.surface.b, 0.18)
                                    : "transparent"
                                border.width: 1
                                border.color: root.theme
                                    ? Qt.rgba(root.theme.outline.r, root.theme.outline.g, root.theme.outline.b, 0.35)
                                    : "transparent"
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.margins: 3
                                width: Math.round(parent.width * 0.07)
                                height: parent.height - 6
                                radius: 2
                                color: root.theme ? Qt.rgba(root.theme.surface.r, root.theme.surface.g, root.theme.surface.b, 0.75) : "#1b1a19"
                            }
                        }

                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 12
                            spacing: 1

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: monitorCard.modelData.name
                                color: monitorCard.modelData.name === root.selectedName
                                    ? (root.theme ? root.theme.primary : "#ffffff")
                                    : root.labelColor
                                font.family: root.monoFont
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: monitorCard.modelData.width + "×" + monitorCard.modelData.height
                                    + (monitorCard.modelData.physical.length > 0 ? " · " + monitorCard.modelData.physical : "")
                                color: root.mutedColor
                                font.family: root.font
                                font.pixelSize: 11
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectOutput(monitorCard.modelData.name)
                        }
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: displayCol.implicitHeight + 36
            radius: 18
            color: root.cardColor

            Column {
                id: displayCol
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                Row {
                    width: parent.width

                    Column {
                        width: parent.width - outSummary.width - 16
                        spacing: 2

                        Text {
                            text: root.currentOutput() ? root.currentOutput().name : "No outputs"
                            color: root.labelColor
                            font.family: root.monoFont
                            font.pixelSize: 18
                            font.weight: Font.Medium
                        }

                        Text {
                            width: parent.width
                            text: root.currentOutput() && root.currentOutput().model.length > 0
                                ? root.currentOutput().model
                                : " "
                            color: root.mutedColor
                            font.family: root.font
                            font.pixelSize: root.theme ? root.theme.textS : 13
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        id: outSummary
                        text: root.currentOutput() ? root.currentOutput().summary : ""
                        color: root.mutedColor
                        font.family: root.monoFont
                        font.pixelSize: root.theme ? root.theme.textS : 13
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignRight
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: root.theme ? Qt.rgba(root.theme.outline.r, root.theme.outline.g, root.theme.outline.b, 0.18) : "transparent"
                }

                Row {
                    width: parent.width
                    spacing: 20

                    Column {
                        width: Math.round((parent.width - 20) * 0.44)
                        spacing: 8

                        Text {
                            text: "Resolution"
                            color: root.labelColor
                            font.family: root.font
                            font.pixelSize: root.theme ? root.theme.textBody : 16
                        }

                        Rectangle {
                            width: parent.width
                            height: 112
                            radius: 14
                            color: root.fieldColor
                            clip: true

                            ListView {
                                anchors.fill: parent
                                anchors.margins: 6
                                clip: true
                                model: root.currentOutput() ? root.currentOutput().resolutions : []
                                spacing: 2
                                boundsBehavior: Flickable.StopAtBounds

                                delegate: Rectangle {
                                    id: resRow
                                    required property var modelData

                                    width: ListView.view.width
                                    height: 32
                                    radius: 16
                                    color: resRow.modelData.key === root.draftRes
                                        ? (root.theme ? root.theme.primaryContainer : "#3a3836")
                                        : resHover.containsMouse
                                            ? (root.theme ? root.theme.surfaceContainer : "#242220")
                                            : "transparent"

                                    Text {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: resRow.modelData.label
                                        color: resRow.modelData.key === root.draftRes
                                            ? (root.theme ? root.theme.m3onPrimaryContainer : "#ffffff")
                                            : root.labelColor
                                        font.family: root.font
                                        font.pixelSize: root.theme ? root.theme.textS : 13
                                    }

                                    Text {
                                        anchors.right: parent.right
                                        anchors.rightMargin: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: resRow.modelData.key === (root.currentOutput() ? root.currentOutput().res : "")
                                        text: root.theme ? root.theme.iconCheck : ""
                                        color: root.theme ? root.theme.primary : "#ffffff"
                                        font.family: root.theme ? root.theme.iconFamily : "monospace"
                                        font.pixelSize: 14
                                    }

                                    MouseArea {
                                        id: resHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.chooseRes(resRow.modelData.key)
                                    }
                                }
                            }
                        }
                    }

                    Column {
                        width: parent.width - Math.round((parent.width - 20) * 0.44) - 20
                        spacing: 8

                        Text {
                            text: "Refresh rate"
                            color: root.labelColor
                            font.family: root.font
                            font.pixelSize: root.theme ? root.theme.textBody : 16
                        }

                        Grid {
                            width: parent.width
                            columns: 3
                            spacing: 6

                            Repeater {
                                model: root.modesFor(root.draftRes)

                                Rectangle {
                                    id: hzChip
                                    required property var modelData
                                    width: Math.round((parent.width - 12) / 3)
                                    height: 32
                                    radius: 16
                                    color: hzChip.modelData.mode === root.draftMode
                                        ? (root.theme ? root.theme.primary : "#ffffff")
                                        : (hzHover.containsMouse ? (root.theme ? root.theme.surfaceContainerHighest : "#3a3836") : root.fieldColor)

                                    Text {
                                        anchors.centerIn: parent
                                        text: hzChip.modelData.label
                                        color: hzChip.modelData.mode === root.draftMode
                                            ? (root.theme ? root.theme.m3onPrimary : "#000000")
                                            : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                                        font.family: root.font
                                        font.pixelSize: root.theme ? root.theme.textS : 13
                                    }

                                    MouseArea {
                                        id: hzHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.draftMode = hzChip.modelData.mode
                                    }
                                }
                            }
                        }

                        Text {
                            topPadding: 6
                            text: "Scale"
                            color: root.labelColor
                            font.family: root.font
                            font.pixelSize: root.theme ? root.theme.textBody : 16
                        }

                        Row {
                            id: scaleRow
                            width: parent.width
                            spacing: 6

                            Repeater {
                                model: root.scaleValues

                                Rectangle {
                                    id: scaleChip
                                    required property real modelData
                                    width: Math.round((scaleRow.width - 24) / 5)
                                    height: 32
                                    radius: 16
                                    color: Math.abs(scaleChip.modelData - root.draftScale) < 0.001
                                        ? (root.theme ? root.theme.primary : "#ffffff")
                                        : (scaleHover.containsMouse ? (root.theme ? root.theme.surfaceContainerHighest : "#3a3836") : root.fieldColor)

                                    Text {
                                        anchors.centerIn: parent
                                        text: Math.round(scaleChip.modelData * 100) + "%"
                                        color: Math.abs(scaleChip.modelData - root.draftScale) < 0.001
                                            ? (root.theme ? root.theme.m3onPrimary : "#000000")
                                            : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                                        font.family: root.font
                                        font.pixelSize: root.theme ? root.theme.textS : 13
                                    }

                                    MouseArea {
                                        id: scaleHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.draftScale = scaleChip.modelData
                                    }
                                }
                            }
                        }

                        Text {
                            topPadding: 6
                            text: "Rotation"
                            color: root.labelColor
                            font.family: root.font
                            font.pixelSize: root.theme ? root.theme.textBody : 16
                        }

                        Row {
                            id: rotRow
                            width: parent.width
                            spacing: 6

                            Repeater {
                                model: root.transforms

                                Rectangle {
                                    id: rotChip
                                    required property var modelData
                                    width: Math.round((rotRow.width - 18) / 4)
                                    height: 32
                                    radius: 16
                                    color: rotChip.modelData.value === root.draftTransform
                                        ? (root.theme ? root.theme.primary : "#ffffff")
                                        : (rotHover.containsMouse ? (root.theme ? root.theme.surfaceContainerHighest : "#3a3836") : root.fieldColor)

                                    Text {
                                        anchors.centerIn: parent
                                        text: rotChip.modelData.label
                                        color: rotChip.modelData.value === root.draftTransform
                                            ? (root.theme ? root.theme.m3onPrimary : "#000000")
                                            : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                                        font.family: root.font
                                        font.pixelSize: root.theme ? root.theme.textS : 13
                                    }

                                    MouseArea {
                                        id: rotHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.draftTransform = rotChip.modelData.value
                                    }
                                }
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: 12

                    Text {
                        width: parent.width - applyBtn.width - 12
                        text: root.status.length > 0
                            ? root.status
                            : "Changes are written to your niri config and applied right away"
                        color: root.mutedColor
                        font.family: root.font
                        font.pixelSize: root.theme ? root.theme.textS : 13
                        elide: Text.ElideRight
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Rectangle {
                        id: applyBtn
                        width: 104
                        height: 40
                        radius: 20
                        color: root.hasChanges()
                            ? (root.theme ? root.theme.primary : "#ffffff")
                            : (root.theme ? root.theme.surfaceContainer : "#242220")
                        opacity: root.hasChanges() ? 1 : 0.55

                        Text {
                            anchors.centerIn: parent
                            text: "Apply"
                            color: root.hasChanges()
                                ? (root.theme ? root.theme.m3onPrimary : "#000000")
                                : root.mutedColor
                            font.family: root.font
                            font.pixelSize: root.theme ? root.theme.textS : 13
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            enabled: root.hasChanges()
                            onClicked: root.applyOutput()
                        }
                    }
                }
            }
        }

        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "The mode is written as an output block in ~/.config/niri/config.kdl and reloaded, so it survives a reboot."
            color: root.mutedColor
            font.family: root.font
            font.pixelSize: root.theme ? root.theme.textS : 13
            opacity: 0.8
        }
    }
    }
}
