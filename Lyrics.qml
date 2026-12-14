import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property string artist: ""
    property string title: ""
    property string album: ""
    property real length: 0
    property string currentKey: ""

    property bool loading: false
    property bool synced: false
    property bool instr: false
    property var lines: []
    property var store: ({})
    property int attempt: 0
    property string rawText: ""

    readonly property bool hasLyrics: root.lines.length > 0

    function setTrack(a, t, al, len) {
        root.length = len || 0;
        const k = ((a || "") + "\u0001" + (t || "") + "\u0001" + (al || "")).toLowerCase();
        if (k === root.currentKey)
            return;
        root.currentKey = k;
        root.artist = a || "";
        root.title = t || "";
        root.album = al || "";
        root.attempt = 0;
        root.lines = [];
        root.synced = false;
        root.instr = false;
        root.loading = false;
        if (root.title.length === 0)
            return;
        const cached = root.store[k];
        if (cached) {
            root.apply(cached);
            return;
        }
        root.loading = true;
        Qt.callLater(root.fetch);
    }

    function fetch() {
        if (root.currentKey === "" || proc.running)
            return;
        let args = ["curl", "-sf", "--max-time", "10",
            "-H", "User-Agent: selene-shell"];
        if (root.attempt === 0)
            args = args.concat(["--get", "https://lrclib.net/api/get",
                "--data-urlencode", "artist_name=" + root.artist,
                "--data-urlencode", "track_name=" + root.title,
                "--data-urlencode", "album_name=" + root.album,
                "--data-urlencode", "duration=" + Math.round(root.length)]);
        else
            args = args.concat(["--get", "https://lrclib.net/api/search",
                "--data-urlencode", "artist_name=" + root.artist,
                "--data-urlencode", "track_name=" + root.title]);
        proc.command = args;
        proc.running = true;
    }

    function apply(entry) {
        root.loading = false;
        root.synced = entry.synced;
        root.instr = entry.instr;
        root.lines = entry.lines;
    }

    function parse(text) {
        let data = null;
        try {
            data = JSON.parse(text);
        } catch (e) {
            data = null;
        }
        if (!data)
            return null;
        let item = null;
        if (Array.isArray(data)) {
            for (const it of data) {
                if (it && it.syncedLyrics && it.syncedLyrics.length > 0) {
                    item = it;
                    break;
                }
            }
            if (!item)
                item = data.length > 0 ? data[0] : null;
        } else {
            item = data;
        }
        if (!item)
            return null;
        if (item.instrumental === true && !item.syncedLyrics && !item.plainLyrics)
            return { synced: false, instr: true, lines: [] };
        if (item.syncedLyrics && item.syncedLyrics.length > 0) {
            const parsed = root.parseLrc(item.syncedLyrics);
            if (parsed.length > 0)
                return { synced: true, instr: false, lines: parsed };
        }
        if (item.plainLyrics && item.plainLyrics.length > 0)
            return { synced: false, instr: false, lines: root.parsePlain(item.plainLyrics) };
        return null;
    }

    function parseLrc(text) {
        const out = [];
        const re = /\[(\d+):(\d+(?:[.:]\d+)?)\]/g;
        for (const raw of text.split("\n")) {
            re.lastIndex = 0;
            let m = re.exec(raw);
            if (!m)
                continue;
            const body = raw.slice(raw.lastIndexOf("]") + 1).trim();
            if (body.length === 0)
                continue;
            while (m) {
                const t = parseInt(m[1], 10) * 60 + parseFloat(m[2].replace(":", "."));
                if (!isNaN(t))
                    out.push({ t: t, text: body });
                m = re.exec(raw);
            }
        }
        out.sort((a, b) => a.t - b.t);
        return out;
    }

    function parsePlain(text) {
        const out = [];
        for (const raw of text.split("\n")) {
            const line = raw.trim();
            if (line.length === 0)
                continue;
            out.push({ t: 0, text: line });
        }
        return out;
    }

    function indexForTime(t) {
        if (!root.synced || root.lines.length === 0)
            return -1;
        let lo = 0;
        let hi = root.lines.length - 1;
        let best = -1;
        while (lo <= hi) {
            const mid = (lo + hi) >> 1;
            if (root.lines[mid].t <= t + 0.12) {
                best = mid;
                lo = mid + 1;
            } else {
                hi = mid - 1;
            }
        }
        return best;
    }

    function timeForIndex(i) {
        return (i >= 0 && i < root.lines.length) ? root.lines[i].t : 0;
    }

    Process {
        id: proc

        stdout: StdioCollector {
            onStreamFinished: root.rawText = text
        }

        onExited: code => {
            const key = root.currentKey;
            if (code === 0 && root.rawText.length > 0) {
                const entry = root.parse(root.rawText);
                if (entry) {
                    root.store[key] = entry;
                    if (root.currentKey === key)
                        root.apply(entry);
                    return;
                }
            }
            if (root.attempt === 0) {
                root.attempt = 1;
                Qt.callLater(root.fetch);
                return;
            }
            root.loading = false;
            if (root.currentKey === key) {
                root.lines = [];
                root.synced = false;
            }
        }
    }
}
