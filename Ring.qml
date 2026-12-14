import QtQuick

Item {
    id: root

    property real value: 0
    property real startAngle: -90
    property real sweep: 360
    property color fgColor: "#e5a887"
    property color trackColor: "#3a3531"
    property real thickness: 6
    property int segments: 48
    property int animDuration: 500
    property var animCurve: [0.38, 1.21, 0.22, 1.0, 1, 1]

    property bool live: true
    property bool wavy: false
    property real amplitudeMultiplier: 0.5
    property int frequency: 8
    property bool wavePaused: false
    property real wavePhase: 0

    readonly property real size: Math.min(width, height)
    readonly property real radius: Math.max(0, (size - thickness * (1 + (wavy ? amplitudeMultiplier : 0) * 2)) / 2)

    property real shown: root.value
    Behavior on shown {
        NumberAnimation {
            duration: root.animDuration
            easing.bezierCurve: root.animCurve
        }
    }
    readonly property real clamped: Math.max(0, Math.min(1, isNaN(shown) ? 0 : shown))

    readonly property int segCount: Math.max(segments, Math.ceil(2 * Math.PI * radius * Math.abs(sweep) / 360 / 2))

    readonly property int onCount: Math.round(clamped * segCount)
    readonly property real step: sweep / segCount
    readonly property real segLen: Math.max(2, 2 * Math.PI * radius * Math.abs(sweep) / 360 / segCount * 1.6)

    NumberAnimation on wavePhase {
        from: 0
        to: 1
        duration: 2000
        loops: Animation.Infinite
        running: root.wavy && !root.wavePaused && root.live
        easing.type: Easing.Linear
    }

    Repeater {
        model: root.segCount

        delegate: Rectangle {
            required property int index

            readonly property real frac: index / root.segCount
            readonly property real ang: root.startAngle + (index + 0.5) * root.step
            readonly property bool on: index < root.onCount
            readonly property real wobble: root.wavy
                ? root.thickness * root.amplitudeMultiplier
                    * Math.sin(2 * Math.PI * (root.frequency * frac + root.wavePhase))
                : 0
            readonly property real r: root.radius + wobble

            width: root.thickness
            height: root.segLen
            color: on ? root.fgColor : root.trackColor
            opacity: 1

            x: root.size / 2 + r * Math.cos(ang * Math.PI / 180) - width / 2
            y: root.size / 2 + r * Math.sin(ang * Math.PI / 180) - height / 2

            transform: Rotation {
                origin.x: width / 2
                origin.y: height / 2
                angle: ang
            }

            Behavior on color {
                ColorAnimation {
                    duration: 300
                    easing.bezierCurve: [0.2, 0, 0, 1, 1, 1]
                }
            }
        }
    }
}
