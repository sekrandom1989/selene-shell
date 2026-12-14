import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: root
    property var theme
    property bool active: false
    signal closeRequested()

    width: 360
    spacing: 8

    property var entries: []
    property var pending: []
    property string query: ""
    property int selected: 0
    property bool ready: true
    property bool clearArmed: false

    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME")
                                        || (Quickshell.env("HOME") + "/.cache")) + "/selene/clip"

    readonly property var filtered: {
        const q = root.query.trim().toLowerCase();
        const out = [];
        for (let i = 0; i < root.entries.length; i++) {
            const e = root.entries[i];
            if (q.length === 0 || e.text.toLowerCase().indexOf(q) !== -1)
                out.push(e);
        }
        return out;
    }

    function refresh() {
        if (!listProc.running)
            listProc.running = true;
    }

    function copy(id) {
        Quickshell.execDetached(["sh", "-c", "cliphist decode " + id + " | wl-copy"]);
        root.query = "";
        root.closeRequested();
    }

    function remove(id) {
        Quickshell.execDetached(["sh", "-c",
            "cliphist list | awk -F'\\t' -v id=" + id + " '$1==id' | cliphist delete"]);
        deleteTimer.restart();
    }

    function wipe() {
        Quickshell.execDetached(["cliphist", "wipe"]);
        root.clearArmed = false;
        deleteTimer.restart();
    }

    function move(step) {
        const n = root.filtered.length;
        if (n === 0)
            return;
        root.selected = Math.max(0, Math.min(n - 1, root.selected + step));
        list.positionViewAtIndex(root.selected, ListView.Contain);
    }

    onActiveChanged: {
        if (!active)
            return;
        root.query = "";
        search.text = "";
        root.selected = 0;
        root.clearArmed = false;
        root.refresh();
    }

    Component.onCompleted: root.refresh()

    Item {
        width: parent.width
        height: 32

        Text {
            id: headerIcon
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: root.theme ? root.theme.iconClipboard : ""
            color: root.theme ? root.theme.primary : "#ffffff"
            font.family: root.theme ? root.theme.iconFamily : "monospace"
            font.pixelSize: 18
        }

        Text {
            anchors.left: headerIcon.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: "Clipboard"
            color: root.theme ? root.theme.m3onSurface : "#ffffff"
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: root.theme ? root.theme.textBodyMedium : 19
            font.weight: Font.Medium
        }

        Rectangle {
            id: clearBtn
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: root.clearArmed ? 62 : 28
            height: 28
            radius: 14
            visible: root.entries.length > 0
            color: root.clearArmed
                 ? (root.theme ? root.theme.errorContainer : "#ffdddd")
                 : (root.theme ? root.theme.surfaceContainerHighest : "#3a3836")

            Behavior on width {
                NumberAnimation {
                    duration: root.theme ? root.theme.durDefault : 200
                    easing.bezierCurve: root.theme ? root.theme.easingStandard : [0.2, 0, 0, 1]
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.clearArmed ? "Clear?" : (root.theme ? root.theme.iconDelete : "")
                color: root.clearArmed
                     ? (root.theme ? root.theme.m3onErrorContainer : "#000000")
                     : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                font.family: root.clearArmed
                     ? (root.theme ? root.theme.fontFamily : "sans")
                     : (root.theme ? root.theme.iconFamily : "monospace")
                font.pixelSize: root.clearArmed ? (root.theme ? root.theme.textS : 13) : 16
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.clearArmed)
                        root.wipe();
                    else
                        root.clearArmed = true;
                }
            }
        }

        Text {
            anchors.right: clearBtn.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: root.filtered.length + (root.filtered.length === 1 ? " item" : " items")
            color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: root.theme ? root.theme.textS : 13
        }
    }

    Rectangle {
        width: parent.width
        height: 34
        radius: root.theme ? root.theme.roundingS : 8
        color: root.theme ? root.theme.surfaceContainerHighest : "#333333"
        border.width: search.activeFocus ? 1.5 : 0
        border.color: root.theme ? root.theme.primary : "#ffffff"

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: root.theme ? root.theme.iconSearch : ""
            color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
            font.family: root.theme ? root.theme.iconFamily : "monospace"
            font.pixelSize: 16
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 34
            anchors.verticalCenter: parent.verticalCenter
            visible: search.text.length === 0
            text: "Search"
            color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: root.theme ? root.theme.textBody : 16
        }

        TextInput {
            id: search
            anchors.fill: parent
            anchors.leftMargin: 34
            anchors.rightMargin: 10
            verticalAlignment: TextInput.AlignVCenter
            color: root.theme ? root.theme.m3onSurface : "#ffffff"
            selectionColor: root.theme ? root.theme.primary : "#ffffff"
            selectedTextColor: root.theme ? root.theme.m3onPrimary : "#000000"
            font.family: root.theme ? root.theme.fontFamily : "sans"
            font.pixelSize: root.theme ? root.theme.textBody : 16
            focus: root.active
            onTextChanged: {
                root.query = text;
                root.selected = 0;
            }
            onAccepted: {
                const e = root.filtered[root.selected];
                if (e)
                    root.copy(e.id);
            }
            Keys.onEscapePressed: root.closeRequested()
            Keys.onUpPressed: root.move(-1)
            Keys.onDownPressed: root.move(1)
            Keys.onDeletePressed: {
                const e = root.filtered[root.selected];
                if (e)
                    root.remove(e.id);
            }
        }
    }

    ListView {
        id: list
        width: parent.width
        height: Math.min(308, root.filtered.length * 44)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.filtered

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            width: list.width
            height: 44
            radius: root.theme ? root.theme.roundingM : 12
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: root.theme ? root.theme.m3onSurface : "#ffffff"
                opacity: row.index === root.selected
                         ? (root.theme ? root.theme.hoverOpacity * 2 : 0.16)
                         : (rowHover.containsMouse ? (root.theme ? root.theme.hoverOpacity : 0.08) : 0)
            }

            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: parent.height - 18
                radius: 1.5
                color: root.theme ? root.theme.primary : "#ffffff"
                opacity: row.index === root.selected ? 1 : 0
            }

            Rectangle {
                id: thumb
                visible: row.modelData.image
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 32
                height: 32
                radius: 6
                color: root.theme ? root.theme.surfaceContainerHighest : "#3a3836"
                clip: true

                Image {
                    anchors.fill: parent
                    source: row.modelData.image
                          ? "file://" + root.cacheDir + "/" + row.modelData.id + ".png" : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                }
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: row.modelData.image ? 52 : 14
                anchors.right: removeBtn.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.label
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                color: root.theme ? root.theme.m3onSurface : "#ffffff"
                font.family: root.theme ? root.theme.fontFamily : "sans"
                font.pixelSize: root.theme ? root.theme.textS : 13
            }

            Rectangle {
                id: removeBtn
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                height: 24
                radius: 12
                opacity: rowHover.containsMouse ? 1 : 0
                color: root.theme ? root.theme.surfaceContainerHighest : "#3a3836"

                Text {
                    anchors.centerIn: parent
                    text: root.theme ? root.theme.iconClose : ""
                    color: root.theme ? root.theme.m3onSurfaceVariant : "#cccccc"
                    font.family: root.theme ? root.theme.iconFamily : "monospace"
                    font.pixelSize: 13
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.remove(row.modelData.id)
                }
            }

            MouseArea {
                id: rowHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.selected = row.index;
                    root.copy(row.modelData.id);
                }
            }
        }
    }

    Text {
        width: parent.width
        height: root.filtered.length === 0 ? 53 : 0
        text: !root.ready ? "cliphist is not installed"
              : root.entries.length === 0 ? "Nothing copied yet"
              : "No matches"
        horizontalAlignment: Text.AlignHCenter
        topPadding: 18
        bottomPadding: 18
        color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
        font.family: root.theme ? root.theme.fontFamily : "sans"
        font.pixelSize: root.theme ? root.theme.textS : 13
    }

    Text {
        width: parent.width
        height: root.filtered.length > 0 ? 18 : 0
        text: "Enter copies · Del deletes"
        horizontalAlignment: Text.AlignHCenter
        color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
        opacity: 0.75
        font.family: root.theme ? root.theme.fontFamily : "sans"
        font.pixelSize: root.theme ? root.theme.textS : 13
    }

    Timer {
        id: deleteTimer
        interval: 400
        onTriggered: root.refresh()
    }

    Timer {
        interval: 2500
        onTriggered: root.clearArmed = false
        running: root.clearArmed
    }

    Process {
        id: listProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                const images = [];
                const lines = text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i];
                    const tab = line.indexOf("\t");
                    if (tab <= 0)
                        continue;
                    const id = parseInt(line.substring(0, tab));
                    if (isNaN(id))
                        continue;
                    const text_ = line.substring(tab + 1).trim();
                    const img = /^\[\[ binary data (.+?) (png|jpe?g|webp|gif|bmp)\b\s*([0-9]+x[0-9]+)?/.exec(text_);
                    if (img)
                        images.push(String(id));
                    out.push({
                        id: id,
                        text: text_,
                        image: !!img,
                        label: img ? "Image · " + (img[3] || img[2]) + " · " + img[1] : text_
                    });
                }
                root.pending = out;
                if (root.selected >= out.length)
                    root.selected = Math.max(0, out.length - 1);
                if (images.length === 0) {
                    root.entries = out;
                    return;
                }
                thumbProc.command = ["sh", Quickshell.shellPath("scripts/clip-thumbs.sh")].concat(images);
                thumbProc.running = true;
            }
        }
    }

    Process {
        id: thumbProc
        onExited: root.entries = root.pending
    }

    Process {
        id: checkProc
        command: ["sh", "-c", "command -v cliphist >/dev/null && command -v wl-copy >/dev/null"]
        onExited: code => root.ready = code === 0
        Component.onCompleted: running = true
    }
}
