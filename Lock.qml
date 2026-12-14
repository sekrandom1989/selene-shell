pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

Scope {
    id: root

    property var theme
    property string wallpaper: ""
    property bool locked: false

    signal unlocked()

    property string errorText: ""
    property string pendingPassword: ""
    property bool authenticating: false
    property bool unlocking: false
    property bool preview: false

    PanelWindow {
        id: previewWin

        visible: root.preview
        color: "transparent"

        WlrLayershell.namespace: "selene-lock-preview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Loader {
            anchors.fill: parent
            active: root.preview

            sourceComponent: Component {
                LockSurface {
                    lockRoot: root
                    theme: root.theme
                    wallpaper: root.wallpaper
                }
            }

            onLoaded: Qt.callLater(() => item.playIntro())
        }
    }

    IpcHandler {
        target: "lockpreview"

        function toggle() { root.preview = !root.preview }
        function open() { root.preview = true }
        function close() { root.preview = false }
    }

    function submit(password) {
        if (password.length === 0 || authenticating || unlocking)
            return;
        root.errorText = "";
        root.authenticating = true;
        root.pendingPassword = password;
        if (pam.active && pam.responseRequired) {
            pam.respond(password);
            root.pendingPassword = "";
        } else if (!pam.active) {
            pam.start();
        } else {
            pam.respond(password);
            root.pendingPassword = "";
        }
    }

    function finishUnlock() {
        root.unlocking = false;
        root.unlocked();
    }

    onLockedChanged: {
        if (locked) {
            root.errorText = "";
            root.pendingPassword = "";
            root.authenticating = false;
            root.unlocking = false;
            root.preview = false;
            lock.locked = true;
        } else if (lock.locked) {
            lock.locked = false;
        }
    }

    WlSessionLock {
        id: lock

        LockWlSurface {
            lockRoot: root
            pam: pam
            theme: root.theme
            wallpaper: root.wallpaper
        }
    }

    PamContext {
        id: pam

        config: "login"
        user: Quickshell.env("USER")

        onPamMessage: (message, isError, responseRequired, responseVisible) => {
            if (isError && message.length > 0)
                root.errorText = message;
            if (!responseRequired)
                return;
            if (root.pendingPassword.length > 0) {
                pam.respond(root.pendingPassword);
                root.pendingPassword = "";
            }
        }

        onResponseRequiredChanged: {
            if (!responseRequired)
                return;
            if (root.pendingPassword.length > 0) {
                pam.respond(root.pendingPassword);
                root.pendingPassword = "";
            }
        }

        onCompleted: result => {
            root.authenticating = false;
            if (result === PamResult.Success) {
                root.unlocking = true;
            } else {
                root.errorText = result === PamResult.MaxTries
                    ? "Too many attempts"
                    : result === PamResult.Error
                        ? "Authentication error"
                        : "Incorrect password";
                pam.abort();
            }
        }

        onError: error => {
            root.authenticating = false;
            root.errorText = "Authentication error";
            pam.abort();
        }
    }
}
