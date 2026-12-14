import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root
    property var theme
    property var notifications
    property var wallpapers
    property var settings
    property bool open: false
    property int page: 0
    property string niriVersion: ""
    property string niriShort: ""
    property string shellVersion: ""
    property int niriGaps: settings ? settings.niriGaps : 10
    property int niriRadius: settings ? settings.niriRadius : 12
    property string kbVariantDraft: ""
    property string kbStatus: ""
    property string themeMode: "auto"

    FileView {
        id: modeFile
        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/selene/mode"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const m = modeFile.text().trim();
            if (m.length > 0)
                root.themeMode = m;
        }
    }

    function setKbLayout(value) {
        if (!root.settings)
            return;
        root.settings.kbLayout = value;
        root.kbStatus = "Layout " + value + " applied";
        Quickshell.execDetached(["python3", Quickshell.shellPath("scripts/niri-config.py"),
                                 "--kb-layout", value, "--reload"]);
    }

    function setKbVariant() {
        if (!root.settings)
            return;
        const value = root.kbVariantDraft.trim();
        root.settings.kbVariant = value;
        root.kbStatus = value.length > 0 ? "Variant " + value + " applied" : "Variant cleared";
        Quickshell.execDetached(["python3", Quickshell.shellPath("scripts/niri-config.py"),
                                 "--kb-variant", value, "--reload"]);
    }

    function setKbRepeat(delay, rate) {
        if (!root.settings)
            return;
        if (delay !== null)
            root.settings.repeatDelay = delay;
        if (rate !== null)
            root.settings.repeatRate = rate;
        root.kbStatus = "Repeat " + root.settings.repeatDelay + " ms · " + root.settings.repeatRate + "/s";
        Quickshell.execDetached(["python3", Quickshell.shellPath("scripts/niri-config.py"),
                                 "--repeat-delay", String(root.settings.repeatDelay),
                                 "--repeat-rate", String(root.settings.repeatRate), "--reload"]);
    }

    signal closeRequested()
    signal wallpapersRequested()
    signal lockRequested()
    signal pageRequested(int index)

    function shortcuts(): var {
        const order = ["launcher toggle", "dashboard toggle", "sidebar toggle",
                       "nexus toggle", "session toggle", "lock toggle"];
        const out = [];
        for (const action of order) {
            for (const bind of keybinds.binds) {
                if (bind.action === action) {
                    out.push({ keys: bind.keys, label: bind.label });
                    break;
                }
            }
        }
        return out;
    }

    readonly property int winWidth: Math.min(900, (screen ? screen.width : 1366) - 120)
    readonly property int winHeight: Math.min(620, (screen ? screen.height : 768) - 120)

    visible: open || prog < 0.999
    color: "transparent"

    property real prog: open ? 0 : 1

    onOpenChanged: {
        scaleAnim.stop();
        scaleAnim.duration = open
            ? (theme ? theme.durEnter : 420)
            : (theme ? theme.durExit : 240);
        scaleAnim.easing.bezierCurve = open
            ? (theme ? theme.easingEnter : [0.38, 1.21, 0.22, 1.0, 1, 1])
            : (theme ? theme.easingExit : [0.3, 0.0, 0.8, 0.15]);
        scaleAnim.to = open ? 0 : 1;
        scaleAnim.start();
        if (open)
            niriInfo.running = true;
    }

    Component.onCompleted: {
        prog = open ? 0 : 1;
        root.kbVariantDraft = root.settings ? (root.settings.kbVariant || "") : "";
    }

    NumberAnimation {
        id: scaleAnim
        target: root
        property: "prog"
    }

    WlrLayershell.namespace: "selene-nexus"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors {
        top: true
        left: true
    }
    margins {
        top: Math.round(((screen ? screen.height : 768) - winHeight) / 2)
        left: Math.round(((screen ? screen.width : 1366) - winWidth) / 2)
    }

    implicitWidth: winWidth
    implicitHeight: winHeight

    FocusScope {
        anchors.fill: parent
        focus: root.open
        scale: 0.94 + 0.06 * (1 - root.prog)
        opacity: 1 - Math.max(0, Math.min(1, (root.prog - 0.5) / 0.5))
        Keys.onPressed: event => {
            if (keybinds.handleKey(event)) {
                event.accepted = true;
                return;
            }
            if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                root.closeRequested();
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: root.theme ? root.theme.roundingXL : 28
            color: root.theme ? root.theme.surfaceContainer : "#1e1c1b"
            border.width: 1
            border.color: root.theme ? Qt.rgba(root.theme.outline.r, root.theme.outline.g, root.theme.outline.b, 0.2) : "transparent"

            Row {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 20

                Rectangle {
                    width: 190
                    height: parent.height
                    radius: root.theme ? root.theme.roundingL : 16
                    color: root.theme ? root.theme.surfaceContainerLow : "#242220"

                    Column {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 4

                        Text {
                            width: parent.width
                            text: "Nexus"
                            color: root.theme ? root.theme.m3onSurface : "#ffffff"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 22
                            font.weight: Font.Medium
                            bottomPadding: 10
                        }

                        Repeater {
                            model: [
                                { label: "Appearance", icon: String.fromCodePoint(0xF0599) },
                                { label: "Notifications", icon: String.fromCodePoint(0xF009A) },
                                { label: "Session", icon: String.fromCodePoint(0xF0425) },
                                { label: "Niri", icon: String.fromCodePoint(0xF0493) },
                                { label: "Display", icon: String.fromCodePoint(0xF0567) },
                                { label: "Region", icon: String.fromCodePoint(0xF01E7) },
                                { label: "Keybinds", icon: String.fromCodePoint(0xF030F) },
                                { label: "About", icon: String.fromCodePoint(0xF02FD) }
                            ]

                            Rectangle {
                                id: navItem
                                required property var modelData
                                required property int index
                                width: parent.width
                                height: 40
                                radius: 20
                                color: index === root.page
                                     ? (root.theme ? root.theme.primaryContainer : "#ffffff")
                                     : (navHover.containsMouse ? (root.theme ? root.theme.surfaceContainerHigh : "#2a2826") : "transparent")

                                Text {
                                    id: navIcon
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: navItem.modelData.icon
                                    color: navItem.index === root.page
                                         ? (root.theme ? root.theme.m3onPrimaryContainer : "#000000")
                                         : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                                    font.family: root.theme ? root.theme.iconFamily : "monospace"
                                    font.pixelSize: 18
                                }

                                Text {
                                    anchors.left: navIcon.right
                                    anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: navItem.modelData.label
                                    color: navItem.index === root.page
                                         ? (root.theme ? root.theme.m3onPrimaryContainer : "#000000")
                                         : (root.theme ? root.theme.m3onSurface : "#ffffff")
                                    font.family: root.theme ? root.theme.fontFamily : "sans"
                                    font.pixelSize: root.theme ? root.theme.textBody : 16
                                }

                                MouseArea {
                                    id: navHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.pageRequested(navItem.index)
                                }
                            }
                        }
                    }
                }

                Item {
                    width: parent.width - 190 - 20
                    height: parent.height

                    KeybindsPage {
                        id: keybinds
                        anchors.fill: parent
                        theme: root.theme
                        active: root.open
                        visible: root.page === 6
                    }

                    DisplayPage {
                        anchors.fill: parent
                        visible: root.page === 4
                        active: root.open && root.page === 4
                        theme: root.theme
                        wallpapers: root.wallpapers
                    }

                    RegionPage {
                        anchors.fill: parent
                        visible: root.page === 5
                        theme: root.theme
                    }

                    Column {
                        anchors.fill: parent
                        visible: root.page === 0
                        spacing: 16

                        Text {
                            text: "Appearance"
                            color: root.theme ? root.theme.m3onSurface : "#ffffff"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 26
                            font.weight: Font.Medium
                        }

                        Text {
                            text: "Colours generated from your wallpaper"
                            color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: root.theme ? root.theme.textS : 13
                        }

                        Rectangle {
                            width: parent.width
                            height: 56
                            radius: 18
                            color: root.theme ? root.theme.surfaceContainerHigh : "#2a2826"

                            Row {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 8

                                Repeater {
                                    model: [
                                        { mode: "dark", label: "Dark" },
                                        { mode: "light", label: "Light" },
                                        { mode: "auto", label: "Auto" }
                                    ]

                                    Rectangle {
                                        id: modeBtn
                                        required property var modelData
                                        width: (parent.width - 16) / 3
                                        height: parent.height
                                        radius: 14
                                        color: root.themeMode === modeBtn.modelData.mode
                                             ? (root.theme ? root.theme.primary : "#ffffff")
                                             : (modeHover.containsMouse ? (root.theme ? root.theme.surfaceContainerHighest : "#3a3836") : "transparent")

                                        Text {
                                            anchors.centerIn: parent
                                            text: modeBtn.modelData.label
                                            color: root.themeMode === modeBtn.modelData.mode
                                                 ? (root.theme ? root.theme.m3onPrimary : "#000000")
                                                 : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                                            font.family: root.theme ? root.theme.fontFamily : "sans"
                                            font.pixelSize: root.theme ? root.theme.textS : 13
                                        }

                                        MouseArea {
                                            id: modeHover
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.themeMode = modeBtn.modelData.mode;
                                                Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/scheme.sh"),
                                                                         "--mode", modeBtn.modelData.mode]);
                                                refreshTimer.restart();
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 56
                            radius: 18
                            color: root.theme ? root.theme.surfaceContainerHigh : "#2a2826"

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                text: "24-hour clock"
                                color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: root.theme ? root.theme.textBody : 16
                            }

                            ToggleSwitch {
                                anchors.right: parent.right
                                anchors.rightMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                theme: root.theme
                                checked: root.settings ? root.settings.clock24h : false
                                onToggled: value => {
                                    if (root.settings)
                                        root.settings.clock24h = value;
                                }
                            }
                        }

                        Row {
                            width: parent.width
                            spacing: 10

                            Rectangle {
                                width: (parent.width - 10) / 2
                                height: 44
                                radius: 22
                                color: root.theme ? root.theme.primaryContainer : "#ffffff"

                                Text {
                                    anchors.centerIn: parent
                                    text: "Regenerate palette"
                                    color: root.theme ? root.theme.m3onPrimaryContainer : "#000000"
                                    font.family: root.theme ? root.theme.fontFamily : "sans"
                                    font.pixelSize: root.theme ? root.theme.textS : 13
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/scheme.sh")]);
                                        refreshTimer.restart();
                                    }
                                }
                            }

                            Rectangle {
                                width: (parent.width - 10) / 2
                                height: 44
                                radius: 22
                                color: root.theme ? root.theme.surfaceContainerHigh : "#2a2826"

                                Text {
                                    anchors.centerIn: parent
                                    text: "Change wallpaper"
                                    color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                    font.family: root.theme ? root.theme.fontFamily : "sans"
                                    font.pixelSize: root.theme ? root.theme.textS : 13
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.closeRequested();
                                        root.wallpapersRequested();
                                    }
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 88
                            radius: 18
                            color: root.theme ? root.theme.surfaceContainerLow : "#242220"

                            Column {
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 10

                                Row {
                                    width: parent.width
                                    spacing: 6

                                    Repeater {
                                        model: root.theme
                                               ? [root.theme.primary, root.theme.secondary, root.theme.tertiary, root.theme.primaryContainer, root.theme.surfaceContainerHighest]
                                               : []

                                        Rectangle {
                                            required property var modelData
                                            width: 20
                                            height: 20
                                            radius: 10
                                            color: modelData
                                        }
                                    }

                                    Item {
                                        width: parent.width - 5 * 20 - 4 * 6 - schemeName.implicitWidth - 6
                                        height: 1
                                    }

                                    Text {
                                        id: schemeName
                                        text: root.theme
                                              ? root.theme.schemeName + " · "
                                                + (root.themeMode === "auto" ? "auto · " : "")
                                                + (root.theme.light ? "light" : "dark")
                                              : "—"
                                        color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                        font.family: root.theme ? root.theme.fontFamily : "sans"
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                    }
                                }

                                Text {
                                    width: parent.width
                                    text: root.wallpapers && root.wallpapers.current.length > 0
                                          ? root.wallpapers.current.split("/").pop()
                                          : "No wallpaper yet"
                                    elide: Text.ElideMiddle
                                    color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                                    font.family: root.theme ? root.theme.fontFamily : "sans"
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }

                    Column {
                        anchors.fill: parent
                        visible: root.page === 1
                        spacing: 16

                        Text {
                            text: "Notifications"
                            color: root.theme ? root.theme.m3onSurface : "#ffffff"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 26
                            font.weight: Font.Medium
                        }

                        Rectangle {
                            width: parent.width
                            height: 56
                            radius: 18
                            color: root.theme ? root.theme.surfaceContainerHigh : "#2a2826"

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Do not disturb"
                                color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: root.theme ? root.theme.textBody : 16
                            }

                            ToggleSwitch {
                                anchors.right: parent.right
                                anchors.rightMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                theme: root.theme
                                checked: root.notifications ? root.notifications.dnd : false
                                onToggled: value => {
                                    if (root.notifications)
                                        root.notifications.dnd = value;
                                }
                            }
                        }

                        Text {
                            text: (root.notifications ? root.notifications.count : 0) + " in history"
                            color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: root.theme ? root.theme.textBody : 16
                        }

                        Rectangle {
                            width: 180
                            height: 40
                            radius: 20
                            color: root.theme ? root.theme.primaryContainer : "#ffffff"

                            Text {
                                anchors.centerIn: parent
                                text: "Clear all"
                                color: root.theme ? root.theme.m3onPrimaryContainer : "#000000"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: root.theme ? root.theme.textS : 13
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (root.notifications)
                                    root.notifications.clearAll()
                            }
                        }

                        Text {
                            topPadding: 6
                            text: "Expire after"
                            color: root.theme ? root.theme.m3onSurface : "#ffffff"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: root.theme ? root.theme.textBody : 16
                        }

                        Row {
                            spacing: 8

                            Repeater {
                                model: [3000, 6000, 10000, 15000]

                                Rectangle {
                                    id: expireChip
                                    required property int modelData
                                    width: expireLabel.implicitWidth + 26
                                    height: 36
                                    radius: 18
                                    color: root.settings && root.settings.notifExpireMs === expireChip.modelData
                                         ? (root.theme ? root.theme.primary : "#ffffff")
                                         : (expireHover.containsMouse ? (root.theme ? root.theme.surfaceContainerHigh : "#2a2826") : (root.theme ? root.theme.surfaceContainerLow : "#242220"))

                                    Text {
                                        id: expireLabel
                                        anchors.centerIn: parent
                                        text: (expireChip.modelData / 1000) + " s"
                                        color: root.settings && root.settings.notifExpireMs === expireChip.modelData
                                             ? (root.theme ? root.theme.m3onPrimary : "#000000")
                                             : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                                        font.family: root.theme ? root.theme.fontFamily : "sans"
                                        font.pixelSize: 12
                                    }

                                    MouseArea {
                                        id: expireHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: if (root.settings)
                                            root.settings.notifExpireMs = expireChip.modelData
                                    }
                                }
                            }
                        }
                    }

                    Column {
                        anchors.fill: parent
                        visible: root.page === 2
                        spacing: 10

                        Text {
                            text: "Session"
                            color: root.theme ? root.theme.m3onSurface : "#ffffff"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 26
                            font.weight: Font.Medium
                        }

                        Repeater {
                            model: [
                                { label: "Lock", icon: String.fromCodePoint(0xF033E), action: "lock" },
                                { label: "Log out", icon: String.fromCodePoint(0xF0343), action: "logout" },
                                { label: "Suspend", icon: String.fromCodePoint(0xF0904), action: "suspend" },
                                { label: "Reboot", icon: String.fromCodePoint(0xF0539), action: "reboot" },
                                { label: "Shut down", icon: String.fromCodePoint(0xF0425), action: "poweroff" }
                            ]

                            Rectangle {
                                id: sessBtn
                                required property var modelData
                                width: parent.width
                                height: 48
                                radius: 16
                                color: modelData.action === "poweroff" && sessHover.containsMouse
                                     ? Qt.rgba(root.theme ? root.theme.error.r : 1, 0.2, 0.2, 0.16)
                                     : (sessHover.containsMouse ? (root.theme ? root.theme.surfaceContainerHigh : "#2a2826") : "transparent")

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: sessBtn.modelData.icon
                                    color: sessBtn.modelData.action === "poweroff"
                                         ? (root.theme ? root.theme.error : "#ff8080")
                                         : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                                    font.family: root.theme ? root.theme.iconFamily : "monospace"
                                    font.pixelSize: 20
                                }

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 48
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: sessBtn.modelData.label
                                    color: sessBtn.modelData.action === "poweroff"
                                         ? (root.theme ? root.theme.error : "#ff8080")
                                         : (root.theme ? root.theme.m3onSurface : "#ffffff")
                                    font.family: root.theme ? root.theme.fontFamily : "sans"
                                    font.pixelSize: root.theme ? root.theme.textBody : 16
                                }

                                MouseArea {
                                    id: sessHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        switch (sessBtn.modelData.action) {
                                        case "lock":
                                            root.closeRequested();
                                            root.lockRequested();
                                            break;
                                        case "logout":
                                            Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]);
                                            break;
                                        case "suspend":
                                            Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/session-action.sh"), "suspend"]);
                                            break;
                                        case "reboot":
                                            Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/session-action.sh"), "reboot"]);
                                            break;
                                        case "poweroff":
                                            Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/session-action.sh"), "poweroff"]);
                                            break;
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Flickable {
                        anchors.fill: parent
                        visible: root.page === 3
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        contentHeight: niriCol.implicitHeight + 4

                        Column {
                            id: niriCol
                            width: parent.width - 8
                            spacing: 12

                            Text {
                                text: "Niri"
                                color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: 26
                                font.weight: Font.Medium
                            }

                            Text {
                                text: root.niriVersion.length > 0 ? root.niriVersion : "niri"
                                color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                                font.family: root.theme ? root.theme.monoFamily : "monospace"
                                font.pixelSize: root.theme ? root.theme.textS : 13
                            }

                            Text {
                                topPadding: 6
                                text: "Window gaps"
                                color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: root.theme ? root.theme.textBody : 16
                            }

                            Row {
                                spacing: 8

                                Repeater {
                                    model: [4, 8, 10, 16, 24]

                                    Rectangle {
                                        id: gapBtn
                                        required property int modelData
                                        width: 64
                                        height: 40
                                        radius: 20
                                        color: gapBtn.modelData === root.niriGaps
                                             ? (root.theme ? root.theme.primary : "#ffffff")
                                             : (gapHover.containsMouse ? (root.theme ? root.theme.surfaceContainerHigh : "#2a2826") : (root.theme ? root.theme.surfaceContainerLow : "#242220"))

                                        Text {
                                            anchors.centerIn: parent
                                            text: "" + gapBtn.modelData
                                            color: gapBtn.modelData === root.niriGaps
                                                 ? (root.theme ? root.theme.m3onPrimary : "#000000")
                                                 : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                                            font.family: root.theme ? root.theme.fontFamily : "sans"
                                            font.pixelSize: root.theme ? root.theme.textS : 13
                                        }

                                        MouseArea {
                                            id: gapHover
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.niriGaps = gapBtn.modelData;
                                                if (root.settings)
                                                    root.settings.niriGaps = gapBtn.modelData;
                                                Quickshell.execDetached(["python3", Quickshell.shellPath("scripts/niri-config.py"),
                                                                         "--gaps", String(gapBtn.modelData), "--reload"]);
                                                niriInfo.running = true;
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                topPadding: 6
                                text: "Corner radius"
                                color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: root.theme ? root.theme.textBody : 16
                            }

                            Row {
                                spacing: 8

                                Repeater {
                                    model: [0, 8, 12, 16, 24]

                                    Rectangle {
                                        id: radBtn
                                        required property int modelData
                                        width: 64
                                        height: 40
                                        radius: 20
                                        color: radBtn.modelData === root.niriRadius
                                             ? (root.theme ? root.theme.primary : "#ffffff")
                                             : (radHover.containsMouse ? (root.theme ? root.theme.surfaceContainerHigh : "#2a2826") : (root.theme ? root.theme.surfaceContainerLow : "#242220"))

                                        Text {
                                            anchors.centerIn: parent
                                            text: "" + radBtn.modelData
                                            color: radBtn.modelData === root.niriRadius
                                                 ? (root.theme ? root.theme.m3onPrimary : "#000000")
                                                 : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                                            font.family: root.theme ? root.theme.fontFamily : "sans"
                                            font.pixelSize: root.theme ? root.theme.textS : 13
                                        }

                                        MouseArea {
                                            id: radHover
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.niriRadius = radBtn.modelData;
                                                if (root.settings)
                                                    root.settings.niriRadius = radBtn.modelData;
                                                Quickshell.execDetached(["python3", Quickshell.shellPath("scripts/niri-config.py"),
                                                                         "--radius", String(radBtn.modelData), "--reload"]);
                                                niriInfo.running = true;
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: 180
                                height: 40
                                radius: 20
                                color: root.theme ? root.theme.primaryContainer : "#ffffff"

                                Text {
                                    anchors.centerIn: parent
                                    text: "Reload config"
                                    color: root.theme ? root.theme.m3onPrimaryContainer : "#000000"
                                    font.family: root.theme ? root.theme.fontFamily : "sans"
                                    font.pixelSize: root.theme ? root.theme.textS : 13
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Quickshell.execDetached(["niri", "msg", "action", "load-config-file"]);
                                        niriInfo.running = true;
                                    }
                                }
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "Spacing and corner radius are saved to your niri config and reloaded right away."
                                color: root.theme ? root.theme.m3onSurfaceVariant : "#888888"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: root.theme ? root.theme.textS : 13
                                opacity: 0.8
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: root.theme
                                    ? Qt.rgba(root.theme.outline.r, root.theme.outline.g, root.theme.outline.b, 0.18)
                                    : "#333333"
                            }

                            Text {
                                text: "Keyboard"
                                color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: root.theme ? root.theme.textBody : 16
                                font.weight: Font.Medium
                            }

                            Text {
                                text: "Layout"
                                color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: root.theme ? root.theme.textS : 13
                            }

                            Row {
                                spacing: 8

                                Repeater {
                                    model: ["us", "latam", "es", "gb", "de", "fr", "br"]

                                    Rectangle {
                                        id: layoutChip
                                        required property string modelData
                                        width: 56
                                        height: 40
                                        radius: 20
                                        color: root.settings && root.settings.kbLayout === layoutChip.modelData
                                            ? (root.theme ? root.theme.primary : "#ffffff")
                                            : layoutHover.containsMouse
                                                ? (root.theme ? root.theme.surfaceContainerHigh : "#2a2826")
                                                : (root.theme ? root.theme.surfaceContainerLow : "#242220")

                                        Text {
                                            anchors.centerIn: parent
                                            text: layoutChip.modelData
                                            color: root.settings && root.settings.kbLayout === layoutChip.modelData
                                                ? (root.theme ? root.theme.m3onPrimary : "#000000")
                                                : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                                            font.family: root.theme ? root.theme.fontFamily : "sans"
                                            font.pixelSize: root.theme ? root.theme.textS : 13
                                        }

                                        MouseArea {
                                            id: layoutHover
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.setKbLayout(layoutChip.modelData)
                                        }
                                    }
                                }
                            }

                            Text {
                                text: "Variant"
                                color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: root.theme ? root.theme.textS : 13
                            }

                            Row {
                                spacing: 8

                                Rectangle {
                                    width: 200
                                    height: 40
                                    radius: 20
                                    color: root.theme ? root.theme.surfaceContainerLow : "#242220"

                                    TextInput {
                                        id: variantField
                                        anchors.fill: parent
                                        anchors.leftMargin: 16
                                        anchors.rightMargin: 16
                                        verticalAlignment: TextInput.AlignVCenter
                                        text: root.kbVariantDraft
                                        color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                        selectionColor: root.theme ? root.theme.primary : "#ffffff"
                                        selectedTextColor: root.theme ? root.theme.m3onPrimary : "#000000"
                                        font.family: root.theme ? root.theme.fontFamily : "sans"
                                        font.pixelSize: root.theme ? root.theme.textS : 13
                                        onTextChanged: root.kbVariantDraft = text
                                        onAccepted: root.setKbVariant()
                                    }

                                    Text {
                                        anchors.fill: parent
                                        anchors.leftMargin: 16
                                        verticalAlignment: Text.AlignVCenter
                                        visible: variantField.text.length === 0
                                        text: "intl, nodeadkeys…"
                                        color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                                        font.family: root.theme ? root.theme.fontFamily : "sans"
                                        font.pixelSize: root.theme ? root.theme.textS : 13
                                    }
                                }

                                Rectangle {
                                    width: 92
                                    height: 40
                                    radius: 20
                                    color: variantHover.containsMouse
                                        ? (root.theme ? root.theme.surfaceContainerHigh : "#2a2826")
                                        : (root.theme ? root.theme.surfaceContainerLow : "#242220")

                                    Text {
                                        anchors.centerIn: parent
                                        text: "Apply"
                                        color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                        font.family: root.theme ? root.theme.fontFamily : "sans"
                                        font.pixelSize: root.theme ? root.theme.textS : 13
                                    }

                                    MouseArea {
                                        id: variantHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.setKbVariant()
                                    }
                                }
                            }

                            Text {
                                text: "Repeat delay"
                                color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: root.theme ? root.theme.textS : 13
                            }

                            Row {
                                spacing: 8

                                Repeater {
                                    model: [200, 300, 400, 500, 600]

                                    Rectangle {
                                        id: delayChip
                                        required property int modelData
                                        width: 64
                                        height: 40
                                        radius: 20
                                        color: root.settings && root.settings.repeatDelay === delayChip.modelData
                                            ? (root.theme ? root.theme.primary : "#ffffff")
                                            : delayHover.containsMouse
                                                ? (root.theme ? root.theme.surfaceContainerHigh : "#2a2826")
                                                : (root.theme ? root.theme.surfaceContainerLow : "#242220")

                                        Text {
                                            anchors.centerIn: parent
                                            text: delayChip.modelData + " ms"
                                            color: root.settings && root.settings.repeatDelay === delayChip.modelData
                                                ? (root.theme ? root.theme.m3onPrimary : "#000000")
                                                : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                                            font.family: root.theme ? root.theme.fontFamily : "sans"
                                            font.pixelSize: root.theme ? root.theme.textS : 13
                                        }

                                        MouseArea {
                                            id: delayHover
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.setKbRepeat(delayChip.modelData, root.settings.repeatRate)
                                        }
                                    }
                                }
                            }

                            Text {
                                text: "Repeat rate"
                                color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: root.theme ? root.theme.textS : 13
                            }

                            Row {
                                spacing: 8

                                Repeater {
                                    model: [20, 25, 30, 40, 50]

                                    Rectangle {
                                        id: rateChip
                                        required property int modelData
                                        width: 64
                                        height: 40
                                        radius: 20
                                        color: root.settings && root.settings.repeatRate === rateChip.modelData
                                            ? (root.theme ? root.theme.primary : "#ffffff")
                                            : rateHover.containsMouse
                                                ? (root.theme ? root.theme.surfaceContainerHigh : "#2a2826")
                                                : (root.theme ? root.theme.surfaceContainerLow : "#242220")

                                        Text {
                                            anchors.centerIn: parent
                                            text: rateChip.modelData + "/s"
                                            color: root.settings && root.settings.repeatRate === rateChip.modelData
                                                ? (root.theme ? root.theme.m3onPrimary : "#000000")
                                                : (root.theme ? root.theme.m3onSurfaceVariant : "#cccccc")
                                            font.family: root.theme ? root.theme.fontFamily : "sans"
                                            font.pixelSize: root.theme ? root.theme.textS : 13
                                        }

                                        MouseArea {
                                            id: rateHover
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.setKbRepeat(root.settings.repeatDelay, rateChip.modelData)
                                        }
                                    }
                                }
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: root.kbStatus.length > 0
                                    ? root.kbStatus
                                    : "The layout is written to your niri config and reloaded right away."
                                color: root.theme ? root.theme.m3onSurfaceVariant : "#888888"
                                font.family: root.theme ? root.theme.fontFamily : "sans"
                                font.pixelSize: root.theme ? root.theme.textS : 13
                                opacity: 0.8
                            }
                        }
                    }

                    Column {
                        anchors.fill: parent
                        visible: root.page === 7
                        spacing: 8

                        Text {
                            text: "About"
                            color: root.theme ? root.theme.m3onSurface : "#ffffff"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 26
                            font.weight: Font.Medium
                        }

                        Rectangle {
                            width: parent.width
                            height: 96
                            radius: 22
                            color: root.theme ? root.theme.surfaceContainerHigh : "#2a2826"

                            Row {
                                anchors.fill: parent
                                anchors.margins: 16
                                spacing: 14

                                Rectangle {
                                    width: 68
                                    height: 68
                                    radius: 20
                                    color: root.theme ? root.theme.primaryContainer : "#ffffff"

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.theme ? root.theme.iconMoon : ""
                                        color: root.theme ? root.theme.m3onPrimaryContainer : "#000000"
                                        font.family: root.theme ? root.theme.iconFamily : "monospace"
                                        font.pixelSize: 34
                                    }
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1

                                    Text {
                                        text: "Selene"
                                        color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                        font.family: root.theme ? root.theme.fontFamily : "sans"
                                        font.pixelSize: 26
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        text: "A desktop shell for niri"
                                        color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                                        font.family: root.theme ? root.theme.fontFamily : "sans"
                                        font.pixelSize: 13
                                    }

                                    Text {
                                        text: "Bar, dashboard, notifications, launcher and settings"
                                        color: root.theme ? root.theme.m3onSurfaceVariant : "#888888"
                                        font.family: root.theme ? root.theme.fontFamily : "sans"
                                        font.pixelSize: 11
                                        opacity: 0.85
                                    }
                                }
                            }
                        }

                        Row {
                            width: parent.width
                            spacing: 8

                            Repeater {
                                model: [
                                    { label: "Niri", value: root.niriShort },
                                    { label: "Quickshell", value: root.shellVersion },
                                    { label: "Theme", value: root.theme ? root.theme.schemeName + " · " + (root.themeMode === "auto" ? "auto · " : "") + (root.theme.light ? "light" : "dark") : "—" }
                                ]

                                Rectangle {
                                    id: statCard
                                    required property var modelData
                                    width: (parent.width - 16) / 3
                                    height: 60
                                    radius: 16
                                    color: root.theme ? root.theme.surfaceContainerLow : "#242220"

                                    Column {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 12
                                        anchors.topMargin: 10
                                        spacing: 2

                                        Text {
                                            text: statCard.modelData.label
                                            color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                                            font.family: root.theme ? root.theme.fontFamily : "sans"
                                            font.pixelSize: 10
                                            opacity: 0.85
                                        }

                                        Text {
                                            width: parent.width
                                            text: statCard.modelData.value.length > 0 ? statCard.modelData.value : "—"
                                            color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                            font.family: root.theme ? root.theme.fontFamily : "sans"
                                            font.pixelSize: 14
                                            font.weight: Font.Medium
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            topPadding: 2
                            text: "Shell shortcuts"
                            color: root.theme ? root.theme.m3onSurfaceVariant : "#aaaaaa"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 11
                            opacity: 0.85
                        }

                        Repeater {
                            model: root.shortcuts()

                            Item {
                                required property var modelData
                                width: parent.width
                                height: 26

                                Rectangle {
                                    id: scKey
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: scKeyLabel.implicitWidth + 16
                                    height: 24
                                    radius: 7
                                    color: root.theme ? root.theme.surfaceContainerHighest : "#3a3836"

                                    Text {
                                        id: scKeyLabel
                                        anchors.centerIn: parent
                                        text: modelData.keys
                                        color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                        font.family: root.theme ? root.theme.monoFamily : "monospace"
                                        font.pixelSize: 11
                                    }
                                }

                                Text {
                                    anchors.left: scKey.right
                                    anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.label
                                    color: root.theme ? root.theme.m3onSurface : "#ffffff"
                                    font.family: root.theme ? root.theme.fontFamily : "sans"
                                    font.pixelSize: 13
                                }
                            }
                        }

                        Text {
                            width: parent.width
                            text: "Everything you change here is saved automatically"
                            color: root.theme ? root.theme.m3onSurfaceVariant : "#888888"
                            font.family: root.theme ? root.theme.fontFamily : "sans"
                            font.pixelSize: 11
                            opacity: 0.75
                            elide: Text.ElideMiddle
                        }
                    }
                }
            }
        }
    }

    Process {
        id: niriInfo
        command: ["sh", "-c", "niri --version 2>/dev/null | head -n1; c=\"${XDG_CONFIG_HOME:-$HOME/.config}/niri/config.kdl\"; grep -m1 -E '^[[:space:]]*gaps[[:space:]]' \"$c\" | awk '{print $2}'; grep -m1 'geometry-corner-radius' \"$c\" | awk '{print $2}'; qs --version 2>/dev/null | awk '{print $2}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n");
                if (l[0]) {
                    root.niriVersion = l[0];
                    const parts = l[0].split(" ");
                    root.niriShort = parts.length > 1 ? parts[1] : l[0];
                }
                const g = parseInt(l[1]);
                if (!isNaN(g)) {
                    root.niriGaps = g;
                    if (root.settings)
                        root.settings.niriGaps = g;
                }
                const r = parseInt(l[2]);
                if (!isNaN(r)) {
                    root.niriRadius = r;
                    if (root.settings)
                        root.settings.niriRadius = r;
                }
                if (l[3])
                    root.shellVersion = l[3].trim();
            }
        }
    }
}
