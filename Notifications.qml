import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Item {
    id: root

    property bool dnd: false
    property bool suppressPopups: false
    property var popups: []
    readonly property var history: server.trackedNotifications ? server.trackedNotifications.values : []
    readonly property int count: history.length

    signal popped(var notification)

    onSuppressPopupsChanged: if (suppressPopups)
        popups = []

    function remove(n) {
        root.popups = root.popups.filter(x => x !== n);
    }

    function clearAll() {
        for (const n of root.history.slice())
            n.dismiss();
        root.popups = [];
    }

    function dismiss(n) {
        root.remove(n);
        n.dismiss();
    }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        actionsSupported: true
        actionIconsSupported: true
        imageSupported: true
        inlineReplySupported: true

        onNotification: n => {
            n.tracked = true;
            if (root.dnd || root.suppressPopups)
                return;
            root.popups = [n].concat(root.popups).slice(0, 3);
            root.popped(n);
        }
    }
}
