import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var theme
    property var weather
    property var sys
    property var media
    property bool active: true
    property bool use24h: false

    property date now: new Date()
    property date calMonth: new Date()

    implicitWidth: 839
    implicitHeight: 374

    readonly property string todayKey: root.now.getFullYear() + "/" + root.now.getMonth() + "/" + root.now.getDate()
    readonly property date today: {
        const parts = root.todayKey.split("/");
        return new Date(+parts[0], +parts[1], +parts[2]);
    }
    readonly property bool calIsCurrent: calMonth.getFullYear() === now.getFullYear()
        && calMonth.getMonth() === now.getMonth()

    function two(n) {
        return n < 10 ? "0" + n : "" + n;
    }

    readonly property int hour12: ((root.now.getHours() + 11) % 12) + 1
    readonly property string hourStr: two(root.use24h ? root.now.getHours() : root.hour12)
    readonly property string minuteStr: two(root.now.getMinutes())
    readonly property string amPmStr: root.now.getHours() < 12 ? "AM" : "PM"

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]
    readonly property string monthTitle: {
        const m = root.monthNames[root.calMonth.getMonth()];
        return m.charAt(0).toUpperCase() + m.slice(1) + " " + root.calMonth.getFullYear();
    }

    Timer {
        interval: 1000
        running: root.active
        repeat: true
        onTriggered: root.now = new Date()
    }

    onActiveChanged: if (active)
        now = new Date()

    property real calAnimX: 0
    property real calAnimOpacity: 1
    property date pendingMonth: root.calMonth

    readonly property var dayCells: root.buildDays()
    readonly property int todayIndex: {
        for (let i = 0; i < root.dayCells.length; i++) {
            if (root.dayCells[i].today)
                return i;
        }
        return -1;
    }

    function buildDays() {
        const shown = root.calMonth;
        const first = new Date(shown.getFullYear(), shown.getMonth(), 1);
        const start = (first.getDay() + 6) % 7;
        const dim = new Date(shown.getFullYear(), shown.getMonth() + 1, 0).getDate();
        const prevDim = new Date(shown.getFullYear(), shown.getMonth(), 0).getDate();
        const t = root.today;
        const out = [];
        for (let i = 0; i < 42; i++) {
            const n = i - start + 1;
            let day = n;
            let muted = false;
            if (n < 1) {
                day = prevDim + n;
                muted = true;
            } else if (n > dim) {
                day = n - dim;
                muted = true;
            }
            const isToday = !muted && day === t.getDate()
                && shown.getMonth() === t.getMonth()
                && shown.getFullYear() === t.getFullYear();
            out.push({ day: day, muted: muted, today: isToday });
        }
        return out;
    }

    function animateToMonth(target: date, direction: int) {
        if (monthAnim.running)
            return;
        monthAnim.direction = direction;
        root.pendingMonth = target;
        monthAnim.restart();
    }

    function shiftMonth(delta: int) {
        const m = root.calMonth;
        root.animateToMonth(new Date(m.getFullYear(), m.getMonth() + delta, 1), delta > 0 ? -1 : 1);
    }

    function goToday() {
        const diff = (root.today.getFullYear() - root.calMonth.getFullYear()) * 12
            + (root.today.getMonth() - root.calMonth.getMonth());
        if (diff === 0)
            return;
        root.animateToMonth(new Date(root.today.getFullYear(), root.today.getMonth(), 1), diff > 0 ? -1 : 1);
    }

    SequentialAnimation {
        id: monthAnim
        property int direction: 1

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "calAnimX"
                to: 20 * monthAnim.direction
                duration: 350
                easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1]
            }
            NumberAnimation {
                target: root
                property: "calAnimOpacity"
                to: 0
                duration: 150
                easing.bezierCurve: [0.31, 0.94, 0.34, 1, 1, 1]
            }
        }
        ScriptAction {
            script: {
                root.calMonth = root.pendingMonth;
                root.calAnimX = -20 * monthAnim.direction;
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "calAnimX"
                to: 0
                duration: 500
                easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1]
            }
            NumberAnimation {
                target: root
                property: "calAnimOpacity"
                to: 1
                duration: 200
                easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
            }
        }
    }

    property int faceVersion: 0

    Process {
        id: faceProc

        command: ["sh", "-c",
            "f=$(zenity --file-selection --title='Choose a profile picture' " +
            "--file-filter='Images | *.png *.jpg *.jpeg *.webp' 2>/dev/null) && " +
            "[ -n \"$f\" ] && cp \"$f\" \"$HOME/.face\" && " +
            "notify-send -a selene -u low 'Profile picture updated'"]
        onExited: root.faceVersion++
    }

    GridLayout {
        anchors.fill: parent
        rowSpacing: 12
        columnSpacing: 12

        Card {
            Layout.columnSpan: 2
            Layout.preferredWidth: 275
            Layout.preferredHeight: 112
            radius: 42

            Row {
                anchors.centerIn: parent
                spacing: 20

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.weather ? root.weather.glyph : ""
                    font.family: root.theme.iconFamily
                    font.pixelSize: 76
                    renderType: Text.NativeRendering
                    color: root.theme.secondary

                    Behavior on color {
                        ColorAnimation {
                            duration: 300
                            easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                        }
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 140
                    spacing: 0

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.weather ? root.weather.temp : "--"
                        font.family: root.theme.textFamily
                        font.pixelSize: 37
                        font.weight: Font.DemiBold
                        color: root.theme.primary

                        Behavior on color {
                            ColorAnimation {
                                duration: 300
                                easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                            }
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width
                        text: root.weather ? root.weather.description : ""
                        font.family: root.theme.textFamily
                        font.pixelSize: 16
                        color: root.theme.m3onSurface
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                }
            }
        }

        Card {
            Layout.column: 2
            Layout.columnSpan: 3
            Layout.preferredWidth: 340
            Layout.fillHeight: true
            radius: 28

            Item {
                id: pfp

                x: 46
                y: 16
                width: 80
                height: 80

                Image {
                    id: face

                    anchors.fill: parent
                    source: "file://" + Quickshell.env("HOME") + "/.face?" + root.faceVersion
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: faceMask
                    }
                }

                Rectangle {
                    id: faceMask

                    anchors.fill: parent
                    radius: width / 2
                    color: "white"
                    visible: false
                    layer.enabled: true
                }

                Text {
                    anchors.centerIn: parent
                    visible: face.status !== Image.Ready
                    text: root.theme.iconAccount
                    font.family: root.theme.iconFamily
                    font.pixelSize: 44
                    renderType: Text.NativeRendering
                    color: root.theme.m3onSurfaceVariant
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: root.theme.scrim
                    opacity: pfpMouse.containsMouse && face.status === Image.Ready ? 0.4 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 200
                            easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                        }
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: 44
                        height: 44
                        radius: 12
                        rotation: 45
                        color: root.theme.primary
                        scale: pfpMouse.pressed ? 0.9 : pfpMouse.containsMouse ? 1 : 0.7

                        Behavior on scale {
                            NumberAnimation {
                                duration: 350
                                easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1]
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            rotation: -45
                            text: root.theme.iconAccountEdit
                            font.family: root.theme.iconFamily
                            font.pixelSize: 20
                            renderType: Text.NativeRendering
                            color: root.theme.m3onPrimary
                        }
                    }
                }

                MouseArea {
                    id: pfpMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    visible: face.status === Image.Ready
                    onClicked: faceProc.running = true
                }
            }

            Item {
                id: gem

                x: 20
                y: 16
                width: 46
                height: 46

                Rectangle {
                    anchors.centerIn: parent
                    width: 33
                    height: 33
                    radius: 9
                    rotation: 45
                    color: root.theme.primaryContainer

                    Behavior on color {
                        ColorAnimation {
                            duration: 300
                            easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        rotation: -45
                        text: root.theme.iconLauncher
                        font.family: root.theme.iconFamily
                        font.pixelSize: 17
                        renderType: Text.NativeRendering
                        color: root.theme.m3onPrimaryContainer
                    }
                }
            }

            Rectangle {
                id: wmPill

                x: 136
                y: 20
                width: wmRow.implicitWidth + 24
                height: 32
                radius: 20
                color: root.theme.secondaryContainer

                Behavior on color {
                    ColorAnimation {
                        duration: 300
                        easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                    }
                }

                Row {
                    id: wmRow

                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.theme.iconWindow
                        font.family: root.theme.iconFamily
                        font.pixelSize: 15
                        renderType: Text.NativeRendering
                        color: root.theme.m3onSecondaryContainer
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: (root.sys ? root.sys.wm : "niri") + "..."
                        font.family: root.theme.textFamily
                        font.pixelSize: 15
                        font.italic: true
                        color: root.theme.m3onSecondaryContainer
                    }
                }
            }

            Rectangle {
                x: 148
                y: 44
                width: 15
                height: 15
                radius: width / 2
                color: root.theme.secondaryContainer
            }
            Rectangle {
                x: 134
                y: 55
                width: 10
                height: 10
                radius: width / 2
                color: root.theme.secondaryContainer
            }

            Item {
                id: uptime

                x: 94
                y: 58
                width: 46
                height: 46

                Rectangle {
                    anchors.centerIn: parent
                    width: 42
                    height: 42
                    radius: 14
                    color: root.theme.tertiaryContainer

                    Behavior on color {
                        ColorAnimation {
                            duration: 300
                            easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: root.theme.iconClockUp
                        font.family: root.theme.iconFamily
                        font.pixelSize: 18
                        renderType: Text.NativeRendering
                        color: root.theme.m3onTertiaryContainer
                    }
                }
            }

            Text {
                x: 148
                y: uptime.y
                width: parent.width - x - 28
                height: uptime.height
                verticalAlignment: Text.AlignVCenter
                text: "up " + (root.sys ? root.sys.uptimeShort : "")
                font.family: root.theme.textFamily
                font.pixelSize: 16
                color: root.theme.m3onSurface
                elide: Text.ElideRight
            }
        }

        Card {
            Layout.row: 1
            Layout.preferredWidth: 110
            Layout.fillHeight: true
            radius: 16

            Column {
                anchors.centerIn: parent
                width: parent.width
                spacing: -6

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.hourStr
                    font.family: root.theme.textFamily
                    font.pixelSize: 37
                    font.weight: Font.DemiBold
                    color: root.theme.secondary
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "•••"
                    font.family: root.theme.textFamily
                    font.pixelSize: 33
                    color: root.theme.primary
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.minuteStr
                    font.family: root.theme.textFamily
                    font.pixelSize: 37
                    font.weight: Font.DemiBold
                    color: root.theme.secondary
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !root.use24h
                    text: root.amPmStr
                    font.family: root.theme.textFamily
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                    color: root.theme.primary
                }
            }
        }

        Card {
            id: calCard

            Layout.row: 1
            Layout.column: 1
            Layout.columnSpan: 3
            Layout.fillWidth: true
            Layout.preferredHeight: 250
            radius: 28

            Item {
                id: calInner

                anchors.fill: parent
                anchors.margins: 16

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.MiddleButton
                    onClicked: root.goToday()
                    onWheel: event => {
                        if (event.angleDelta.y > 0)
                            root.shiftMonth(-1);
                        else if (event.angleDelta.y < 0)
                            root.shiftMonth(1);
                    }
                }

                StateLayer {
                    id: monthButton

                    x: 30
                    width: calInner.width - 60
                    height: 30
                    radius: pressed ? 12 : 15
                    color: root.theme.primary
                    disabled: root.calIsCurrent
                    onClicked: root.goToday()
                }

                Text {
                    x: monthButton.x
                    width: monthButton.width
                    height: monthButton.height
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: root.monthTitle
                    font.family: root.theme.textFamily
                    font.pixelSize: 19
                    font.weight: Font.Medium
                    color: root.theme.primary
                    opacity: root.calAnimOpacity
                    transform: Translate { x: root.calAnimX }
                }

                Item {
                    x: 0
                    y: 2
                    width: 26
                    height: 26

                    Text {
                        anchors.centerIn: parent
                        text: root.theme.iconChevronLeft
                        font.family: root.theme.iconFamily
                        font.pixelSize: 17
                        renderType: Text.NativeRendering
                        color: root.theme.m3onSurfaceVariant
                    }
                    StateLayer {
                        anchors.fill: parent
                        radius: 13
                        color: root.theme.primary
                        onClicked: root.shiftMonth(-1)
                    }
                }
                Item {
                    x: calInner.width - 26
                    y: 2
                    width: 26
                    height: 26

                    Text {
                        anchors.centerIn: parent
                        text: root.theme.iconChevronRight
                        font.family: root.theme.iconFamily
                        font.pixelSize: 17
                        renderType: Text.NativeRendering
                        color: root.theme.m3onSurfaceVariant
                    }
                    StateLayer {
                        anchors.fill: parent
                        radius: 13
                        color: root.theme.primary
                        onClicked: root.shiftMonth(1)
                    }
                }

                Row {
                    id: weekRow

                    y: 34
                    width: parent.width
                    height: 18

                    Repeater {
                        model: ["M", "T", "W", "T", "F", "S", "S"]

                        delegate: Text {
                            required property string modelData
                            required property int index

                            width: weekRow.width / 7
                            height: 18
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: modelData
                            font.family: root.theme.textFamily
                            font.pixelSize: 16
                            font.weight: Font.Medium
                            color: index >= 5 ? root.theme.tertiary : root.theme.m3onSurface
                        }
                    }
                }

                Item {
                    id: calBody

                    y: 56
                    width: parent.width
                    height: parent.height - 56
                    opacity: root.calAnimOpacity
                    transform: Translate { x: root.calAnimX }

                    readonly property real cellW: width / 7
                    readonly property real rowGap: 3
                    readonly property real cellH: (height - rowGap * 5) / 6

                    Rectangle {
                        id: todayBlob

                        width: 32
                        height: 32
                        radius: width / 2
                        color: root.theme.primary
                        opacity: root.todayIndex >= 0 ? 1 : 0

                        x: root.todayIndex >= 0
                            ? (root.todayIndex % 7) * calBody.cellW + (calBody.cellW - width) / 2
                            : 0
                        y: root.todayIndex >= 0
                            ? Math.floor(root.todayIndex / 7) * (calBody.cellH + calBody.rowGap)
                                + (calBody.cellH - height) / 2
                            : 0

                        Behavior on x {
                            NumberAnimation {
                                duration: 500
                                easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1]
                            }
                        }
                        Behavior on y {
                            NumberAnimation {
                                duration: 500
                                easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1]
                            }
                        }
                        Behavior on opacity {
                            NumberAnimation {
                                duration: 200
                                easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                            }
                        }
                    }

                    Grid {
                        id: daysGrid

                        width: parent.width
                        columns: 7
                        rowSpacing: 3
                        columnSpacing: 0

                        Repeater {
                            model: root.dayCells

                            delegate: Item {
                                required property var modelData
                                required property int index

                                readonly property int col: index % 7
                                readonly property bool weekend: col >= 5

                                width: calBody.cellW
                                height: calBody.cellH

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.day
                                    font.family: root.theme.textFamily
                                    font.pixelSize: 16
                                    font.weight: modelData.today ? Font.DemiBold : Font.Normal
                                    color: modelData.today
                                        ? root.theme.m3onPrimary
                                        : modelData.muted
                                            ? root.theme.m3onSurfaceVariant
                                            : weekend
                                                ? root.theme.tertiary
                                                : root.theme.m3onSurfaceVariant
                                    opacity: modelData.muted ? 0.4 : 1
                                }
                            }
                        }
                    }
                }
            }
        }

        Card {
            Layout.row: 1
            Layout.column: 4
            Layout.preferredWidth: 104
            Layout.fillHeight: true
            radius: 16

            Column {
                anchors.centerIn: parent
                spacing: 12

                Repeater {
                    model: [
                        { "glyph": root.theme.iconCpu, "value": root.sys ? root.sys.cpu : 0, "col": root.theme.primary },
                        { "glyph": root.theme.iconRam, "value": root.sys ? root.sys.mem : 0, "col": root.theme.tertiary },
                        { "glyph": root.theme.iconDisk, "value": root.sys ? root.sys.disk : 0, "col": root.theme.secondary }
                    ]

                    delegate: Item {
                        required property var modelData

                        width: 64
                        height: 64

                        Ring {
                            anchors.fill: parent
                            thickness: 6
                            segments: 56
                            value: modelData.value / 100
                            fgColor: modelData.col
                            trackColor: root.theme.secondaryContainer
                        }

                        Text {
                            anchors.centerIn: parent
                            text: modelData.glyph
                            font.family: root.theme.iconFamily
                            font.pixelSize: 30
                            renderType: Text.NativeRendering
                            color: modelData.col
                        }
                    }
                }
            }
        }

        Card {
            id: mediaCard

            Layout.row: 0
            Layout.column: 5
            Layout.rowSpan: 2
            Layout.preferredWidth: 200
            Layout.fillHeight: true
            radius: 56

            readonly property real coverInset: 22
            readonly property real coverSize: 200 - coverInset * 2

            Item {
                id: coverWrap

                x: mediaCard.coverInset
                y: mediaCard.coverInset
                width: mediaCard.coverSize
                height: mediaCard.coverSize

                Rectangle {
                    id: coverMask

                    anchors.fill: parent
                    radius: width / 2
                    color: "white"
                    visible: false
                    layer.enabled: true
                }

                Item {
                    id: coverShadow

                    anchors.fill: parent
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowBlur: 0.6
                        shadowColor: root.theme ? root.theme.outline : "#8f877e"
                        shadowOpacity: 0.3
                    }

                    Image {
                        id: cover

                        anchors.fill: parent
                        source: root.media ? root.media.artUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: coverMask
                        }
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: root.theme.surfaceContainerHigh
                    visible: cover.status !== Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: cover.status !== Image.Ready
                    text: root.theme.iconMusicNote
                    font.family: root.theme.iconFamily
                    font.pixelSize: 44
                    renderType: Text.NativeRendering
                    color: root.theme.m3onSurfaceVariant
                    opacity: 0.55
                }
            }

            Ring {
                anchors.centerIn: coverWrap
                width: coverWrap.width + 16
                height: width
                thickness: 6
                startAngle: -180
                sweep: 180
                segments: 180
                animDuration: 600
                animCurve: [0.2, 0, 0, 1, 1, 1]
                value: root.media ? root.media.progress : 0
                fgColor: root.theme.primary
                trackColor: root.theme.secondaryContainer
                visible: root.media ? root.media.hasMedia : false
                wavy: true
                live: root.active
                amplitudeMultiplier: 0.5
                frequency: 8
                wavePaused: !(root.media && root.media.playing)
            }

            Text {
                id: mTitle

                anchors.horizontalCenter: parent.horizontalCenter
                y: coverWrap.y + coverWrap.height + 12
                width: parent.width - 32
                text: (root.media && root.media.title !== "") ? root.media.title
                    : (root.theme ? "Nothing playing" : "")
                font.family: root.theme.textFamily
                font.pixelSize: 19
                font.weight: Font.Medium
                color: (root.media && root.media.hasMedia) ? root.theme.primary : root.theme.m3onSurfaceVariant
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                        easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
                    }
                }
            }

            Text {
                id: mAlbum

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: mTitle.bottom
                anchors.topMargin: 8
                width: parent.width - 32
                text: root.media && root.media.album !== "" ? root.media.album : "Unknown album"
                font.family: root.theme.textFamily
                font.pixelSize: 16
                color: root.theme.outline
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            Text {
                id: mArtist

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: mAlbum.bottom
                anchors.topMargin: 8
                width: parent.width - 32
                text: (root.media && root.media.artist !== "") ? root.media.artist : "Unknown artist"
                font.family: root.theme.textFamily
                font.pixelSize: 16
                color: root.theme.secondary
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            Row {
                id: controls

                anchors.horizontalCenter: parent.horizontalCenter
                y: mArtist.y + mArtist.implicitHeight + 12
                spacing: 4

                Item {
                    width: 40
                    height: 40

                    Rectangle {
                        anchors.fill: parent
                        radius: 20
                        color: root.theme.secondaryContainer
                    }
                    StateLayer {
                        anchors.fill: parent
                        radius: 20
                        color: root.theme.m3onSecondaryContainer
                        disabled: !(root.media && root.media.hasMedia)
                        onClicked: root.media && Quickshell.execDetached(root.media.command(["previous"]))
                    }
                    Text {
                        anchors.centerIn: parent
                        text: root.theme.iconPrev
                        font.family: root.theme.iconFamily
                        font.pixelSize: 18
                        renderType: Text.NativeRendering
                        color: root.theme.m3onSecondaryContainer
                    }
                }

                Item {
                    width: 80
                    height: 48

                    Rectangle {
                        anchors.fill: parent
                        radius: 24
                        color: root.theme.primary
                    }
                    StateLayer {
                        anchors.fill: parent
                        radius: 24
                        color: root.theme.m3onPrimary
                        disabled: !(root.media && root.media.hasMedia)
                        onClicked: root.media && Quickshell.execDetached(root.media.command(["play-pause"]))
                    }
                    Text {
                        anchors.centerIn: parent
                        text: (root.media && root.media.playing) ? root.theme.iconPause : root.theme.iconPlay
                        font.family: root.theme.iconFamily
                        font.pixelSize: 22
                        renderType: Text.NativeRendering
                        color: root.theme.m3onPrimary
                    }
                }

                Item {
                    width: 40
                    height: 40

                    Rectangle {
                        anchors.fill: parent
                        radius: 20
                        color: root.theme.secondaryContainer
                    }
                    StateLayer {
                        anchors.fill: parent
                        radius: 20
                        color: root.theme.m3onSecondaryContainer
                        disabled: !(root.media && root.media.hasMedia)
                        onClicked: root.media && Quickshell.execDetached(root.media.command(["next"]))
                    }
                    Text {
                        anchors.centerIn: parent
                        text: root.theme.iconNext
                        font.family: root.theme.iconFamily
                        font.pixelSize: 18
                        renderType: Text.NativeRendering
                        color: root.theme.m3onSecondaryContainer
                    }
                }
            }

            AnimatedImage {
                anchors.top: controls.bottom
                anchors.topMargin: 8
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 16
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 32
                anchors.rightMargin: 32

                source: "assets/bongocat.gif"
                fillMode: Image.PreserveAspectFit
                playing: root.media ? root.media.playing : false
                asynchronous: true
                visible: root.media ? root.media.hasMedia : false
            }
        }
    }

    component Card: Rectangle {
        color: root.theme ? root.theme.surfaceContainer : "#262320"

        Behavior on color {
            ColorAnimation {
                duration: 300
                easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
            }
        }
    }
}
