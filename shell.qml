import Quickshell
import Quickshell.Io
import QtQuick

ShellRoot {
    id: shellRoot

    property bool dashboardPinned: false
    property bool dashboardHover: false
    property bool dashboardOpen: dashboardPinned || dashboardHover
    property int dashboardTab: 0

    property string popoutName: ""
    property real popoutAnchor: 0

    property bool popoutIconHover: false
    property bool popoutWindowHover: false
    property bool sessionIconHover: false
    property bool sessionWindowHover: false
    property bool sidebarWindowHover: false
    property bool edgeHover: false

    Timer {
        id: popoutCloseTimer
        interval: 200
        onTriggered: if (!shellRoot.popoutIconHover && !shellRoot.popoutWindowHover)
            shellRoot.popoutName = "";
    }

    Timer {
        id: sessionCloseTimer
        interval: 1600
        onTriggered: if (!shellRoot.sessionIconHover && !shellRoot.sessionWindowHover)
            shellRoot.sessionOpen = false;
    }

    Timer {
        id: sidebarCloseTimer
        interval: 250
        onTriggered: if (!shellRoot.sidebarWindowHover && !shellRoot.edgeHover)
            shellRoot.sidebarOpen = false;
    }

    Timer {
        id: edgeOpenTimer
        interval: 110
        onTriggered: {
            if (!shellRoot.edgeHover || shellRoot.locked || shellRoot.launcherOpen || shellRoot.nexusOpen || shellRoot.sessionOpen)
                return;
            sidebarCloseTimer.stop();
            shellRoot.popoutName = "";
            shellRoot.sidebarOpen = true;
        }
    }

    function hoverPopout(name, centerY, hovered) {
        popoutIconHover = hovered;
        if (hovered) {
            popoutCloseTimer.stop();
            sidebarOpen = false;
            sessionOpen = false;
            popoutName = name;
            popoutAnchor = centerY;
        } else if (!popoutWindowHover) {
            popoutCloseTimer.restart();
        }
    }

    function setPopoutHover(hovered) {
        popoutWindowHover = hovered;
        if (hovered)
            popoutCloseTimer.stop();
        else if (!popoutIconHover)
            popoutCloseTimer.restart();
    }

    function hoverSession(hovered) {
        sessionIconHover = hovered;
        if (hovered && !locked) {
            sessionCloseTimer.stop();
            closeOverlaysExceptSession();
            sessionOpen = true;
        } else if (!sessionWindowHover) {
            sessionCloseTimer.interval = 1600;
            sessionCloseTimer.restart();
        }
    }

    function setSessionHover(hovered) {
        sessionWindowHover = hovered;
        if (hovered) {
            sessionCloseTimer.stop();
        } else if (!sessionIconHover) {
            sessionCloseTimer.interval = 250;
            sessionCloseTimer.restart();
        }
    }

    function hoverEdge(hovered) {
        edgeHover = hovered;
        if (hovered && !locked && !launcherOpen && !nexusOpen && !sessionOpen) {
            edgeOpenTimer.restart();
        } else {
            edgeOpenTimer.stop();
            if (!sidebarWindowHover)
                sidebarCloseTimer.restart();
        }
    }

    function setSidebarHover(hovered) {
        sidebarWindowHover = hovered;
        if (hovered)
            sidebarCloseTimer.stop();
        else if (!edgeHover)
            sidebarCloseTimer.restart();
    }

    function hoverDashboardTop(hovered) {
        if (!hovered || locked || fullscreen)
            return;
        if (launcherOpen || nexusOpen)
            return;
        sidebarOpen = false;
        sessionOpen = false;
        popoutName = "";
        dashboardHover = true;
    }

    function closeOverlaysExceptSession() {
        launcherOpen = false;
        sidebarOpen = false;
        nexusOpen = false;
        popoutName = "";
    }

    property bool launcherOpen: false
    property bool sidebarOpen: false
    property bool nexusOpen: false
    property bool sessionOpen: false
    property bool locked: false

    function closeOverlays() {
        launcherOpen = false;
        sidebarOpen = false;
        nexusOpen = false;
        sessionOpen = false;
        popoutName = "";
    }

    function setLocked(v) {
        locked = v;
        if (v) {
            dashboardPinned = false;
            dashboardHover = false;
            closeOverlays();
        }
    }

    function togglePopout(name, centerY) {
        if (popoutName === name) {
            popoutName = "";
        } else {
            popoutName = name;
            popoutAnchor = centerY;
        }
    }

    property bool fullscreen: niriRoot.hasFullscreen
    property real fsProg: fullscreen ? 1 : 0
    Behavior on fsProg {
        NumberAnimation {
            duration: 260
            easing.bezierCurve: [0.2, 0, 0, 1]
        }
    }
    onFullscreenChanged: {
        if (fullscreen) {
            dashboardPinned = false;
            dashboardHover = false;
        }
    }

    onSidebarOpenChanged: if (sidebarOpen) notifRoot.popups = []
    onSessionOpenChanged: if (sessionOpen) notifRoot.popups = []

    IpcHandler {
        target: "dashboard"
        function toggle() {
            if (shellRoot.dashboardPinned || shellRoot.dashboardHover) {
                shellRoot.dashboardPinned = false;
                shellRoot.dashboardHover = false;
            } else {
                shellRoot.dashboardPinned = true;
            }
        }
        function open() { shellRoot.dashboardPinned = true }
        function close() {
            shellRoot.dashboardPinned = false;
            shellRoot.dashboardHover = false;
        }
        function state(): string {
            return (shellRoot.dashboardPinned ? "pinned" : "-") + "|"
                + (shellRoot.dashboardHover ? "hover" : "-") + "|"
                + (shellRoot.dashboardOpen ? "open" : "closed");
        }
        function tab(n: int) {
            shellRoot.dashboardTab = n;
            shellRoot.dashboardPinned = true;
        }
    }

    Theme { id: themeRoot }
    Settings { id: settingsRoot }
    Wallpapers {
        id: wallpapersRoot
        settings: settingsRoot
    }
    Niri { id: niriRoot }
    AppIcons { id: appIconsRoot }

    PolkitPrompt {
        theme: themeRoot
    }
    Lock {
        id: lockRoot
        theme: themeRoot
        wallpaper: wallpapersRoot.current
        locked: shellRoot.locked
        onUnlocked: shellRoot.setLocked(false)
    }
    Notifications {
        id: notifRoot
        dnd: settingsRoot.dnd
        suppressPopups: shellRoot.sidebarOpen || shellRoot.sessionOpen || shellRoot.locked
        onDndChanged: if (dnd !== settingsRoot.dnd)
            settingsRoot.dnd = dnd;
    }

    property int nexusPage: 0

    Shortcut {
        sequence: "Escape"
        enabled: shellRoot.launcherOpen || shellRoot.sidebarOpen || shellRoot.nexusOpen
        onActivated: shellRoot.closeOverlays()
    }

    IpcHandler {
        target: "launcher"
        function toggle() {
            shellRoot.launcherOpen = !shellRoot.launcherOpen;
            if (shellRoot.launcherOpen) {
                shellRoot.sidebarOpen = false;
                shellRoot.nexusOpen = false;
                shellRoot.popoutName = "";
            }
        }
        function open() { toggle() }
        function close() { shellRoot.launcherOpen = false }
    }

    IpcHandler {
        target: "sidebar"
        function toggle() {
            shellRoot.sidebarOpen = !shellRoot.sidebarOpen;
            if (shellRoot.sidebarOpen) {
                shellRoot.launcherOpen = false;
                shellRoot.nexusOpen = false;
                shellRoot.popoutName = "";
            }
        }
        function open() {
            shellRoot.sidebarOpen = true;
            shellRoot.launcherOpen = false;
            shellRoot.nexusOpen = false;
        }
        function close() { shellRoot.sidebarOpen = false }
    }

    IpcHandler {
        target: "session"
        function toggle() {
            shellRoot.sessionOpen = !shellRoot.sessionOpen;
            if (shellRoot.sessionOpen) {
                shellRoot.launcherOpen = false;
                shellRoot.sidebarOpen = false;
                shellRoot.nexusOpen = false;
                shellRoot.popoutName = "";
            }
        }
        function open() { toggle() }
        function close() { shellRoot.sessionOpen = false }
    }

    IpcHandler {
        target: "nexus"
        function toggle() {
            shellRoot.nexusOpen = !shellRoot.nexusOpen;
            if (shellRoot.nexusOpen) {
                shellRoot.launcherOpen = false;
                shellRoot.sidebarOpen = false;
                shellRoot.popoutName = "";
            }
        }
        function open() { toggle() }
        function close() { shellRoot.nexusOpen = false }
        function page(n: int) {
            shellRoot.nexusPage = n;
            shellRoot.nexusOpen = true;
            shellRoot.launcherOpen = false;
            shellRoot.sidebarOpen = false;
            shellRoot.sessionOpen = false;
            shellRoot.popoutName = "";
        }
    }

    IpcHandler {
        target: "lock"
        function toggle() { shellRoot.setLocked(!shellRoot.locked) }
        function lock() { shellRoot.setLocked(true) }
        function unlock() { shellRoot.setLocked(false) }
        function isLocked(): bool { return shellRoot.locked }
    }

    IpcHandler {
        target: "notifications"
        function dnd(state: string) {
            if (state === "on")
                notifRoot.dnd = true;
            else if (state === "off")
                notifRoot.dnd = false;
            else
                notifRoot.dnd = !notifRoot.dnd;
        }
        function clear() { notifRoot.clearAll() }
        function count(): int { return notifRoot.count }
        function popup() { shellRoot.sidebarOpen = true }
    }

    IpcHandler {
        target: "popouts"
        function toggle(name: string) {
            shellRoot.popoutName = shellRoot.popoutName === name ? "" : name;
            if (shellRoot.popoutName !== "" &&
                (shellRoot.popoutAnchor === 0 || shellRoot.popoutName === "clipboard"))
                shellRoot.popoutAnchor = (Quickshell.screens[0] ? Quickshell.screens[0].height / 2 : 400);
        }
        function open(name: string) {
            shellRoot.popoutName = name;
            if (shellRoot.popoutAnchor === 0 || shellRoot.popoutName === "clipboard")
                shellRoot.popoutAnchor = (Quickshell.screens[0] ? Quickshell.screens[0].height / 2 : 400);
        }
        function close() { shellRoot.popoutName = "" }
        function current(): string { return shellRoot.popoutName }
    }

    IpcHandler {
        target: "wallpaper"
        function open() {
            shellRoot.dashboardTab = 4;
            shellRoot.dashboardPinned = true;
        }
        function toggle() {
            if (shellRoot.dashboardPinned && shellRoot.dashboardTab === 4) {
                shellRoot.dashboardPinned = false;
            } else {
                shellRoot.dashboardTab = 4;
                shellRoot.dashboardPinned = true;
            }
        }
        function close() {
            shellRoot.dashboardPinned = false;
            shellRoot.dashboardHover = false;
        }
        function set(path: string) { wallpapersRoot.setWallpaper(path) }
        function scheme(mode: string) {
            const dir = Quickshell.shellPath("scripts");
            const args = ["sh", dir + "/scheme.sh"];
            if (mode)
                args.push("--mode", mode);
            Quickshell.execDetached(args);
        }
        function mode(m: string) { scheme(m) }
        function colors(): string { return themeRoot.schemeName + " · " + (themeRoot.light ? "light" : "dark") }
        function current(): string { return wallpapersRoot.current }
        function list(): string { return wallpapersRoot.items.map(w => w.path).join("\n") }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            Exclusions {
                required property var modelData
                targetScreen: modelData
                theme: themeRoot
            }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            Bar {
                required property var modelData
                screen: modelData
                theme: themeRoot
                niri: niriRoot
                appIcons: appIconsRoot
                settings: settingsRoot
                fsProg: shellRoot.fsProg
                onLauncherRequested: {
                    shellRoot.dashboardHover = false;
                    shellRoot.launcherOpen = !shellRoot.launcherOpen;
                }
                onPopoutRequested: (name, y) => {
                    shellRoot.popoutAnchor = y;
                    shellRoot.popoutName = name;
                }
                onPopoutHovered: (name, y, hovered) => shellRoot.hoverPopout(name, y, hovered)
                onSessionRequested: {
                    shellRoot.closeOverlaysExceptSession();
                    shellRoot.sessionOpen = true;
                }
                onSessionHovered: hovered => shellRoot.hoverSession(hovered)
            }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            EdgeHotspot {
                required property var modelData
                screen: modelData
                theme: themeRoot
                onHovered: hovered => shellRoot.hoverEdge(hovered)
            }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            Osd {
                required property var modelData
                screen: modelData
                theme: themeRoot
            }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            Session {
                required property var modelData
                screen: modelData
                theme: themeRoot
                open: shellRoot.sessionOpen
                onCloseRequested: shellRoot.sessionOpen = false
                onHoverChanged: hovered => shellRoot.setSessionHover(hovered)
            }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            Launcher {
                required property var modelData
                screen: modelData
                theme: themeRoot
                open: shellRoot.launcherOpen
                onCloseRequested: shellRoot.launcherOpen = false
            }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            NotifPopups {
                required property var modelData
                screen: modelData
                theme: themeRoot
                notifications: notifRoot
                appIcons: appIconsRoot
                expireMs: settingsRoot.notifExpireMs
            }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            Sidebar {
                required property var modelData
                screen: modelData
                theme: themeRoot
                notifications: notifRoot
                appIcons: appIconsRoot
                open: shellRoot.sidebarOpen
                onCloseRequested: shellRoot.sidebarOpen = false
                onHoverChanged: hovered => shellRoot.setSidebarHover(hovered)
            }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            Nexus {
                required property var modelData
                screen: modelData
                theme: themeRoot
                notifications: notifRoot
                wallpapers: wallpapersRoot
                settings: settingsRoot
                open: shellRoot.nexusOpen
                page: shellRoot.nexusPage
                onPageRequested: index => shellRoot.nexusPage = index
                onCloseRequested: shellRoot.nexusOpen = false
                onWallpapersRequested: {
                    shellRoot.dashboardTab = 4;
                    shellRoot.dashboardPinned = true;
                }
                onLockRequested: shellRoot.setLocked(true)
            }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            Popouts {
                required property var modelData
                screen: modelData
                theme: themeRoot
                name: shellRoot.popoutName
                anchorY: shellRoot.popoutAnchor
                onCloseRequested: shellRoot.popoutName = ""
                onHoverChanged: hovered => shellRoot.setPopoutHover(hovered)
                onLockRequested: shellRoot.setLocked(true)
            }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            TopHotspot {
                required property var modelData
                screen: modelData
                theme: themeRoot
                onHovered: hovered => shellRoot.hoverDashboardTop(hovered)
            }
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component {
            Dashboard {
                required property var modelData
                screen: modelData
                theme: themeRoot
                wallpapers: wallpapersRoot
                settings: settingsRoot
                tab: shellRoot.dashboardTab
                opened: shellRoot.dashboardOpen
                pinned: shellRoot.dashboardPinned
                onTabRequested: index => shellRoot.dashboardTab = index
                onCloseRequested: {
                    shellRoot.dashboardHover = false;
                    shellRoot.dashboardPinned = false;
                }
            }
        }
    }
}
