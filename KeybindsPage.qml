import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root
    property var theme
    property bool active: false

    property var binds: []
    property var apps: []
    property var filteredApps: []
    property bool appsLoaded: false
    property string mode: ""
    property string query: ""
    property string error: ""
    property string status: ""
    property string combo: ""
    property int captureIndex: -1
    property string captureKind: ""
    property string captureValue: ""
    property string captureLabel: ""
    property int confirmIndex: -1

    readonly property bool capturing: mode === "capture"

    readonly property var shellActions: [
        { kind: "shell", value: "qs -c selene ipc call launcher toggle", label: "Launcher" },
        { kind: "shell", value: "qs -c selene ipc call dashboard toggle", label: "Dashboard" },
        { kind: "shell", value: "qs -c selene ipc call sidebar toggle", label: "Notifications" },
        { kind: "shell", value: "qs -c selene ipc call nexus toggle", label: "Nexus" },
        { kind: "shell", value: "qs -c selene ipc call session toggle", label: "Session" },
        { kind: "shell", value: "qs -c selene ipc call lock toggle", label: "Lock screen" }
    ]

    function color(value, fallback) {
        return root.theme ? root.theme[value] : fallback;
    }

    function refresh() {
        listProc.running = false;
        listProc.running = true;
    }

    function applyList(text) {
        try {
            const data = JSON.parse(text);
            if (!data.ok) {
                root.error = data.error || "Could not read the niri bindings";
                return;
            }
            root.binds = data.binds;
            root.error = "";
        } catch (e) {
            root.error = "Could not read the niri bindings";
        }
    }

    function loadApps() {
        if (root.appsLoaded || appsProc.running)
            return;
        appsProc.running = true;
    }

    function applyApps(text) {
        try {
            root.apps = JSON.parse(text);
            root.appsLoaded = true;
        } catch (e) {
            root.apps = [];
        }
        root.filterApps();
    }

    function filterApps() {
        const needle = root.query.trim().toLowerCase();
        const out = [];
        for (const app of root.apps) {
            if (needle.length > 0 && app.name.toLowerCase().indexOf(needle) < 0)
                continue;
            out.push({ kind: "app", value: app.id, label: app.name, sub: app.comment });
        }
        root.filteredApps = out;
    }

    function openPicker() {
        root.query = "";
        root.filterApps();
        root.mode = "pick";
        root.status = "";
        root.error = "";
        root.loadApps();
    }

    function closeMode() {
        root.mode = "";
        root.combo = "";
        root.captureIndex = -1;
        root.confirmIndex = -1;
    }

    function beginCapture(target) {
        root.captureIndex = -1;
        root.captureKind = target.kind;
        root.captureValue = target.value;
        root.captureLabel = target.label;
        root.combo = "";
        root.mode = "capture";
        search.focus = false;
    }

    function beginRebind(bind) {
        root.captureIndex = bind.index;
        root.captureKind = "";
        root.captureValue = "";
        root.captureLabel = bind.label;
        root.combo = bind.keys;
        root.mode = "capture";
    }

    function removeBind(index) {
        editProc.command = ["python3", Quickshell.shellPath("scripts/niri-binds.py"),
                            "remove", "--index", String(index)];
        editProc.running = true;
        root.status = "Binding removed";
    }

    function requestRemove(index) {
        if (root.confirmIndex === index) {
            root.confirmIndex = -1;
            root.removeBind(index);
            return;
        }
        root.confirmIndex = index;
        confirmTimer.restart();
    }

    function saveCombo() {
        const label = root.captureLabel;
        const keys = root.combo;
        const args = ["python3", Quickshell.shellPath("scripts/niri-binds.py")];
        if (root.captureIndex >= 0) {
            args.push("set-key", "--index", String(root.captureIndex), "--keys", keys);
        } else {
            args.push("add", "--keys", keys);
            if (root.captureKind === "app")
                args.push("--app", root.captureValue);
            else
                args.push("--shell", root.captureValue);
        }
        root.closeMode();
        editProc.command = args;
        editProc.running = true;
        root.status = "Bound " + keys + " to " + label;
    }

    function finishEdit(text) {
        try {
            const data = JSON.parse(text);
            if (!data.ok) {
                root.error = data.error || "niri rejected the change";
                root.status = "";
                return;
            }
        } catch (e) {
            root.error = "Could not update the niri config";
            root.status = "";
            return;
        }
        root.error = "";
        root.refresh();
    }

    function modifiersOf(event) {
        const mods = [];
        if (event.modifiers & Qt.MetaModifier)
            mods.push("Mod");
        if (event.modifiers & Qt.ControlModifier)
            mods.push("Ctrl");
        if (event.modifiers & Qt.AltModifier)
            mods.push("Alt");
        if (event.modifiers & Qt.ShiftModifier)
            mods.push("Shift");
        return mods;
    }

    function keyName(event) {
        const key = event.key;
        if (key >= Qt.Key_A && key <= Qt.Key_Z)
            return String.fromCharCode(key);
        if (key >= Qt.Key_0 && key <= Qt.Key_9)
            return String.fromCharCode(key);
        if (key >= Qt.Key_F1 && key <= Qt.Key_F12)
            return "F" + (key - Qt.Key_F1 + 1);
        switch (key) {
        case Qt.Key_Space: return "Space";
        case Qt.Key_Return: return "Return";
        case Qt.Key_Enter: return "Return";
        case Qt.Key_Tab: return "Tab";
        case Qt.Key_Backspace: return "BackSpace";
        case Qt.Key_Delete: return "Delete";
        case Qt.Key_Insert: return "Insert";
        case Qt.Key_Home: return "Home";
        case Qt.Key_End: return "End";
        case Qt.Key_PageUp: return "Page_Up";
        case Qt.Key_PageDown: return "Page_Down";
        case Qt.Key_Left: return "Left";
        case Qt.Key_Right: return "Right";
        case Qt.Key_Up: return "Up";
        case Qt.Key_Down: return "Down";
        case Qt.Key_Print: return "Print";
        case Qt.Key_Minus: return "minus";
        case Qt.Key_Plus: return "plus";
        case Qt.Key_Equal: return "equal";
        case Qt.Key_Comma: return "comma";
        case Qt.Key_Period: return "period";
        case Qt.Key_Slash: return "Slash";
        case Qt.Key_Backslash: return "backslash";
        case Qt.Key_Apostrophe: return "apostrophe";
        case Qt.Key_Semicolon: return "semicolon";
        case Qt.Key_QuoteLeft: return "grave";
        case Qt.Key_BracketLeft: return "bracketleft";
        case Qt.Key_BracketRight: return "bracketright";
        }
        return "";
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Escape) {
            if (root.mode !== "") {
                root.closeMode();
                return true;
            }
            return false;
        }
        if (root.mode !== "capture")
            return false;
        if (event.isAutoRepeat)
            return true;
        if (event.key === Qt.Key_Meta || event.key === Qt.Key_Control
                || event.key === Qt.Key_Alt || event.key === Qt.Key_Shift)
            return true;
        const name = root.keyName(event);
        if (name.length === 0)
            return true;
        const mods = root.modifiersOf(event);
        if (mods.length === 0) {
            root.status = "Hold Mod, Ctrl or Alt together with the key";
            return true;
        }
        root.combo = mods.join("+") + "+" + name;
        root.saveCombo();
        return true;
    }

    onActiveChanged: if (active)
        refresh()

    onModeChanged: if (mode === "pick")
        search.focus = true

    Component.onCompleted: filterApps()

    Timer {
        id: confirmTimer
        interval: 2500
        onTriggered: root.confirmIndex = -1
    }

    Process {
        id: listProc
        command: ["python3", Quickshell.shellPath("scripts/niri-binds.py"), "list"]
        stdout: StdioCollector {
            onStreamFinished: root.applyList(text)
        }
    }

    Process {
        id: editProc
        stdout: StdioCollector {
            onStreamFinished: root.finishEdit(text)
        }
    }

    Process {
        id: appsProc
        command: ["python3", Quickshell.shellPath("scripts/list-apps.py")]
        stdout: StdioCollector {
            onStreamFinished: root.applyApps(text)
        }
    }

    Column {
        id: head
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 2

        Item {
            width: parent.width
            height: 40

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Keybinds"
                color: root.color("m3onSurface", "#ffffff")
                font.family: root.theme ? root.theme.fontFamily : "sans"
                font.pixelSize: 26
                font.weight: Font.Medium
            }

            Rectangle {
                id: newButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: newRow.width + 26
                height: 34
                radius: 17
                color: newHover.containsMouse ? root.color("primaryContainer", "#ffffff") : root.color("surfaceContainerHigh", "#2a2826")

                Row {
                    id: newRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: String.fromCodePoint(0xF0415)
                        color: root.color("m3onPrimaryContainer", "#000000")
                        font.family: root.theme ? root.theme.iconFamily : "monospace"
                        font.pixelSize: 14
                    }

                    Text {
                        text: "New binding"
                        color: root.color("m3onPrimaryContainer", "#000000")
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    id: newHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.mode === "pick" ? root.closeMode() : root.openPicker()
                }
            }
        }

        Text {
            width: parent.width
            text: root.binds.length + " bindings in the niri config"
            color: root.color("m3onSurfaceVariant", "#aaaaaa")
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: 12
        }
    }

    Text {
        id: note
        anchors.top: head.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        height: 18
        text: root.error.length > 0 ? root.error : root.status
        color: root.error.length > 0 ? root.color("error", "#ff8080") : root.color("m3onSurfaceVariant", "#aaaaaa")
        font.family: root.theme ? root.theme.fontFamily : "sans"
        font.pixelSize: 12
        elide: Text.ElideRight
    }

    ListView {
        id: list
        anchors.top: note.bottom
        anchors.topMargin: 4
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        clip: true
        spacing: 4
        model: root.binds

        delegate: Rectangle {
            id: row
            required property var modelData
            width: list.width
            height: 52
            radius: root.theme ? root.theme.roundingM : 12
            color: rowHover.containsMouse ? root.color("surfaceContainerHigh", "#2a2826") : root.color("surfaceContainerLow", "#242220")

            Behavior on color {
                ColorAnimation { duration: 130 }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                spacing: 8

                Rectangle {
                    Layout.preferredWidth: keyText.implicitWidth + 18
                    Layout.preferredHeight: 28
                    radius: 8
                    color: root.color("surfaceContainerHighest", "#3a3836")

                    Text {
                        id: keyText
                        anchors.centerIn: parent
                        text: row.modelData.keys
                        color: root.color("m3onSurface", "#ffffff")
                        font.family: root.theme ? root.theme.monoFamily : "monospace"
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.label
                        color: root.color("m3onSurface", "#ffffff")
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 14
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.kind === "shell"
                              ? (row.modelData.detail || row.modelData.command)
                              : (row.modelData.kind === "app" ? "application · " + row.modelData.command : row.modelData.action)
                        color: root.color("m3onSurfaceVariant", "#aaaaaa")
                        font.family: root.theme ? root.theme.monoFamily : "monospace"
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        opacity: 0.8
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 14
                    color: editHover.containsMouse ? root.color("surfaceContainerHighest", "#3a3836") : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: String.fromCodePoint(0xF03EB)
                        color: root.color("m3onSurfaceVariant", "#cccccc")
                        font.family: root.theme ? root.theme.iconFamily : "monospace"
                        font.pixelSize: 14
                    }

                    MouseArea {
                        id: editHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.beginRebind(row.modelData)
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 14
                    color: root.confirmIndex === row.modelData.index
                           ? Qt.rgba(root.theme ? root.theme.error.r : 1, root.theme ? root.theme.error.g : 0.4, root.theme ? root.theme.error.b : 0.4, 0.18)
                           : (deleteHover.containsMouse ? root.color("surfaceContainerHighest", "#3a3836") : "transparent")

                    Text {
                        anchors.centerIn: parent
                        text: root.confirmIndex === row.modelData.index
                              ? String.fromCodePoint(0xF012C)
                              : String.fromCodePoint(0xF0156)
                        color: root.confirmIndex === row.modelData.index
                               ? root.color("error", "#ff8080")
                               : root.color("m3onSurfaceVariant", "#cccccc")
                        font.family: root.theme ? root.theme.iconFamily : "monospace"
                        font.pixelSize: 14
                    }

                    MouseArea {
                        id: deleteHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.requestRemove(row.modelData.index)
                    }
                }
            }

            MouseArea {
                id: rowHover
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                z: -1
            }
        }
    }

    Rectangle {
        id: picker
        anchors.fill: parent
        visible: root.mode === "pick"
        radius: root.theme ? root.theme.roundingL : 16
        color: root.color("surfaceContainerLow", "#242220")
        border.width: 1
        border.color: Qt.rgba(root.theme ? root.theme.outline.r : 0.5, root.theme ? root.theme.outline.g : 0.5, root.theme ? root.theme.outline.b : 0.5, 0.25)

        Item {
            anchors.fill: parent
            anchors.margins: 16

            Column {
                id: pickHead
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 8

                Item {
                    width: parent.width
                    height: 28

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Bind an application"
                        color: root.color("m3onSurface", "#ffffff")
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 18
                        font.weight: Font.Medium
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Esc"
                        color: root.color("m3onSurfaceVariant", "#aaaaaa")
                        font.family: root.theme ? root.theme.monoFamily : "monospace"
                        font.pixelSize: 11
                    }
                }

                Text {
                    text: "Shell actions"
                    color: root.color("m3onSurfaceVariant", "#aaaaaa")
                    font.family: root.theme ? root.theme.fontFamily : "sans"
                    font.pixelSize: 11
                    font.letterSpacing: 0.6
                }

                Flow {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: root.shellActions

                        Rectangle {
                            id: chip
                            required property var modelData
                            width: chipLabel.implicitWidth + 22
                            height: 30
                            radius: 15
                            color: chipHover.containsMouse ? root.color("primaryContainer", "#ffffff") : root.color("surfaceContainerHigh", "#2a2826")

                            Text {
                                id: chipLabel
                                anchors.centerIn: parent
                                text: chip.modelData.label
                                color: chipHover.containsMouse ? root.color("m3onPrimaryContainer", "#000000") : root.color("m3onSurface", "#ffffff")
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: 12
                            }

                            MouseArea {
                                id: chipHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.beginCapture(chip.modelData)
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 36
                    radius: 12
                    color: root.color("surfaceContainerHigh", "#2a2826")
                    border.width: search.activeFocus ? 1 : 0
                    border.color: root.color("primary", "#ffffff")

                    TextInput {
                        id: search
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        color: root.color("m3onSurface", "#ffffff")
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 13
                        selectionColor: root.color("primary", "#ffffff")
                        selectedTextColor: root.color("m3onPrimary", "#000000")
                        onTextChanged: {
                            root.query = text;
                            root.filterApps();
                        }
                    }

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        verticalAlignment: Text.AlignVCenter
                        visible: search.text.length === 0
                        text: "Search applications"
                        color: root.color("m3onSurfaceVariant", "#aaaaaa")
                        font.family: root.theme ? root.theme.fontFamily : "sans"
                        font.pixelSize: 13
                        opacity: 0.8
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: search.focus = true
                    }
                }
            }

            ListView {
                anchors.top: pickHead.bottom
                anchors.topMargin: 8
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                clip: true
                spacing: 2
                model: root.filteredApps

                delegate: Rectangle {
                    id: appRow
                    required property var modelData
                    width: ListView.view.width
                    height: 44
                    radius: 10
                    color: appHover.containsMouse ? root.color("surfaceContainerHigh", "#2a2826") : "transparent"

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            width: parent.width
                            text: appRow.modelData.label
                            color: root.color("m3onSurface", "#ffffff")
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 13
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: (appRow.modelData.sub || "").length > 0 ? appRow.modelData.sub : appRow.modelData.value
                            visible: text.length > 0
                            color: root.color("m3onSurfaceVariant", "#aaaaaa")
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 10
                            elide: Text.ElideRight
                            opacity: 0.75
                        }
                    }

                    MouseArea {
                        id: appHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.beginCapture(appRow.modelData)
                    }
                }
            }
        }
    }

    Rectangle {
        id: capture
        anchors.fill: parent
        visible: root.capturing
        radius: root.theme ? root.theme.roundingL : 16
        color: root.color("surfaceContainerLow", "#242220")
        border.width: 1
        border.color: Qt.rgba(root.theme ? root.theme.primary.r : 1, root.theme ? root.theme.primary.g : 1, root.theme ? root.theme.primary.b : 1, 0.35)

        Column {
            anchors.centerIn: parent
            spacing: 10

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: String.fromCodePoint(0xF030F)
                color: root.color("primary", "#ffffff")
                font.family: root.theme ? root.theme.iconFamily : "monospace"
                font.pixelSize: 30
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Press a key combination"
                color: root.color("m3onSurface", "#ffffff")
                font.family: root.theme ? root.theme.fontFamily : "sans"
                font.pixelSize: 18
                font.weight: Font.Medium
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.captureIndex >= 0 ? "Reassigning " + root.captureLabel : "New binding for " + root.captureLabel
                color: root.color("m3onSurfaceVariant", "#aaaaaa")
                font.family: root.theme ? root.theme.fontFamily : "sans"
                font.pixelSize: 12
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: comboText.implicitWidth + 34
                height: 46
                radius: 14
                color: root.color("primaryContainer", "#ffffff")

                Text {
                    id: comboText
                    anchors.centerIn: parent
                    text: root.combo.length > 0 ? root.combo : "…"
                    color: root.color("m3onPrimaryContainer", "#000000")
                    font.family: root.theme ? root.theme.monoFamily : "monospace"
                    font.pixelSize: 15
                    font.weight: Font.Medium
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Hold Mod, Ctrl or Alt · Esc to cancel"
                color: root.color("m3onSurfaceVariant", "#aaaaaa")
                font.family: root.theme ? root.theme.fontFamily : "sans"
                font.pixelSize: 11
                opacity: 0.85
            }
        }
    }
}
