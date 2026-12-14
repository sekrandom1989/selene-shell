import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/selene"
    readonly property string path: dir + "/settings.json"

    property alias dnd: adapter.dnd
    property alias notifExpireMs: adapter.notifExpireMs
    property alias niriGaps: adapter.niriGaps
    property alias niriRadius: adapter.niriRadius
    property alias wallpaperDir: adapter.wallpaperDir
    property alias clock24h: adapter.clock24h
    property alias kbLayout: adapter.kbLayout
    property alias kbVariant: adapter.kbVariant
    property alias repeatDelay: adapter.repeatDelay
    property alias repeatRate: adapter.repeatRate

    property bool loading: true
    property bool dirReady: false

    function save() {
        if (!loading && dirReady)
            saveTimer.restart();
    }

    onDndChanged: save()
    onNotifExpireMsChanged: save()
    onNiriGapsChanged: save()
    onNiriRadiusChanged: save()
    onWallpaperDirChanged: save()
    onClock24hChanged: save()
    onKbLayoutChanged: save()
    onKbVariantChanged: save()
    onRepeatDelayChanged: save()
    onRepeatRateChanged: save()

    Process {
        id: prepare
        command: ["sh", "-c",
            "mkdir -p \"$1\" || exit 1; [ -f \"$2\" ] || printf '{}\\n' > \"$2\"",
            "sh", root.dir, root.path]
        running: true
        onExited: {
            root.dirReady = true;
            file.reload();
        }
    }

    FileView {
        id: file
        path: root.path
        blockLoading: true
        atomicWrites: true
        onLoaded: root.loading = false
        onLoadFailed: if (root.dirReady)
            root.loading = false

        JsonAdapter {
            id: adapter
            property bool dnd: false
            property int notifExpireMs: 6000
            property int niriGaps: 10
            property int niriRadius: 12
            property string wallpaperDir: ""
            property bool clock24h: false
            property string kbLayout: "us"
            property string kbVariant: ""
            property int repeatDelay: 600
            property int repeatRate: 25
        }
    }

    Timer {
        id: saveTimer
        interval: 300
        onTriggered: file.writeAdapter()
    }
}
