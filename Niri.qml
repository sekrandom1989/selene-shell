import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property var workspaces: []
    property var windows: []
    property var outputs: ({})
    property int focusedWindowId: -1
    property var keyboardLayouts: []
    property int activeLayout: 0

    function isWindowFullscreen(w) {
        if (!w || !w.layout || !w.layout.tile_size)
            return false;
        const ws = (root.workspaces || []).find(x => x.id === w.workspace_id);
        if (!ws)
            return false;
        const out = root.outputs[ws.output];
        const l = out ? out.logical : null;
        if (!l)
            return false;
        const t = w.layout.tile_size;
        return Math.abs(t[0] - l.width) < 2 && Math.abs(t[1] - l.height) < 2;
    }

    readonly property bool hasFullscreen: (root.windows || []).some(w => root.isWindowFullscreen(w))

    function hasFullscreenOn(outputName) {
        const list = root.windows || [];
        for (let i = 0; i < list.length; i++) {
            const ws = (root.workspaces || []).find(x => x.id === list[i].workspace_id);
            if (ws && ws.output === outputName && root.isWindowFullscreen(list[i]))
                return true;
        }
        return false;
    }

    readonly property var focusedWindow: {
        const ws = root.windows;
        if (!ws || ws.length === 0)
            return null;
        for (let i = 0; i < ws.length; i++)
            if (ws[i].is_focused)
                return ws[i];
        if (root.focusedWindowId >= 0) {
            for (let j = 0; j < ws.length; j++)
                if (ws[j].id === root.focusedWindowId)
                    return ws[j];
        }
        return null;
    }

    readonly property string focusedAppId: {
        const w = root.focusedWindow;
        return w && w.app_id ? w.app_id : "";
    }

    readonly property string focusedTitle: {
        const w = root.focusedWindow;
        if (!w) return "";
        return w.title && w.title !== "" ? w.title : (w.app_id || "");
    }

    function workspacesFor(outputName) {
        const list = (root.workspaces || []).filter(w => w.output === outputName);
        list.sort((a, b) => a.idx - b.idx);
        return list;
    }

    function run(args) {
        Quickshell.execDetached(args);
    }

    function focusWorkspaceRelative(dir) {
        run(["niri", "msg", "action", dir > 0 ? "focus-workspace-down" : "focus-workspace-up"]);
    }

    function focusWorkspace(idx) {
        run(["niri", "msg", "action", "focus-workspace", "" + idx]);
    }

    function focusWindow(id) {
        run(["niri", "msg", "action", "focus-window", "--id", "" + id]);
    }

    function handleLine(line) {
        if (!line || line.length === 0)
            return;
        let e;
        try {
            e = JSON.parse(line);
        } catch (err) {
            return;
        }

        if (e.WorkspacesChanged) {
            root.workspaces = e.WorkspacesChanged.workspaces || [];
            return;
        }
        if (e.WindowsChanged) {
            root.windows = e.WindowsChanged.windows || [];
            return;
        }
        if (e.WindowLayoutsChanged) {
            const changes = e.WindowLayoutsChanged.changes || [];
            if (changes.length === 0) return;
            const list = (root.windows || []).slice();
            let changed = false;
            for (const c of changes) {
                const i = list.findIndex(x => x.id === c[0]);
                if (i < 0) continue;
                list[i] = Object.assign({}, list[i], { layout: c[1] });
                changed = true;
            }
            if (changed) root.windows = list;
            return;
        }
        if (e.WindowOpenedOrChanged) {
            const w = e.WindowOpenedOrChanged.window;
            if (!w) return;
            const list = (root.windows || []).slice();
            const i = list.findIndex(x => x.id === w.id);
            if (i >= 0) list[i] = w;
            else list.push(w);
            root.windows = list;
            if (w.is_focused) root.focusedWindowId = w.id;
            return;
        }
        if (e.WindowClosed) {
            const id = e.WindowClosed.id;
            root.windows = (root.windows || []).filter(x => x.id !== id);
            if (root.focusedWindowId === id) root.focusedWindowId = -1;
            return;
        }
        if (e.WindowFocusChanged) {
            const id = (e.WindowFocusChanged.id === null || e.WindowFocusChanged.id === undefined) ? -1 : e.WindowFocusChanged.id;
            root.focusedWindowId = id;
            root.windows = (root.windows || []).map(x => Object.assign({}, x, { is_focused: x.id === id }));
            return;
        }
        if (e.WorkspaceActivated) {
            const id = e.WorkspaceActivated.id;
            const focused = e.WorkspaceActivated.focused;
            const target = (root.workspaces || []).find(w => w.id === id);
            const out = target ? target.output : null;
            root.workspaces = (root.workspaces || []).map(w => {
                if (w.output !== out) return w;
                return Object.assign({}, w, {
                    is_active: w.id === id,
                    is_focused: focused ? (w.id === id) : w.is_focused
                });
            });
            return;
        }
        if (e.WorkspaceUrgencyChanged) {
            const id = e.WorkspaceUrgencyChanged.id;
            root.workspaces = (root.workspaces || []).map(w =>
                w.id === id ? Object.assign({}, w, { is_urgent: e.WorkspaceUrgencyChanged.urgent }) : w);
            return;
        }
        if (e.WindowUrgencyChanged) {
            const id = e.WindowUrgencyChanged.id;
            root.windows = (root.windows || []).map(w =>
                w.id === id ? Object.assign({}, w, { is_urgent: e.WindowUrgencyChanged.urgent }) : w);
            return;
        }
        if (e.OutputsChanged) {
            initOutputs.running = true;
            return;
        }
        if (e.KeyboardLayoutsChanged) {
            root.keyboardLayouts = e.KeyboardLayoutsChanged.layouts || [];
            return;
        }
        if (e.KeyboardLayoutSwitched) {
            root.activeLayout = e.KeyboardLayoutSwitched.idx;
            return;
        }
    }

    Process {
        id: initWorkspaces
        command: ["niri", "msg", "--json", "workspaces"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.workspaces = JSON.parse(text) || []; } catch (e) {}
            }
        }
    }

    Process {
        id: initWindows
        command: ["niri", "msg", "--json", "windows"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.windows = JSON.parse(text) || [];
                    for (const w of root.windows)
                        if (w.is_focused) root.focusedWindowId = w.id;
                } catch (e) {}
            }
        }
    }

    Process {
        id: initLayouts
        command: ["niri", "msg", "--json", "keyboard-layouts"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.keyboardLayouts = JSON.parse(text) || []; } catch (e) {}
            }
        }
    }

    Process {
        id: initOutputs
        command: ["niri", "msg", "--json", "outputs"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.outputs = JSON.parse(text) || {}; } catch (e) {}
            }
        }
    }

    Process {
        id: events
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => root.handleLine(line)
        }
        onExited: retry.start()
    }

    Timer {
        id: retry
        interval: 1500
        repeat: false
        onTriggered: events.running = true
    }
}
