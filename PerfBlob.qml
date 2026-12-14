import QtQuick

Canvas {
    id: root

    property real value: 0
    property color color: "#e5a887"

    readonly property int lobes: value < 0.4 ? 4 : value < 0.8 ? 8 : 10

    property real depth: value < 0.4 ? 0.06 : value < 0.8 ? 0.16 : 0.26

    Behavior on depth {
        NumberAnimation {
            duration: 450
            easing.bezierCurve: [0.38, 1.21, 0.22, 1.0, 1, 1]
        }
    }

    Behavior on value {
        NumberAnimation {
            duration: 700
            easing.bezierCurve: [0.34, 0.8, 0.34, 1.0, 1, 1]
        }
    }

    onValueChanged: requestPaint()
    onColorChanged: requestPaint()
    onDepthChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        const cx = width / 2;
        const cy = height / 2;
        const radius = Math.min(width, height) / 2 - 2;
        if (radius <= 0)
            return;
        ctx.beginPath();
        for (let a = 0; a <= 360; a += 2) {
            const rad = a * Math.PI / 180;
            const r = radius * (1 - root.depth * (0.5 + 0.5 * Math.cos(root.lobes * rad)));
            const x = cx + r * Math.cos(rad);
            const y = cy + r * Math.sin(rad);
            if (a === 0)
                ctx.moveTo(x, y);
            else
                ctx.lineTo(x, y);
        }
        ctx.closePath();
        ctx.fillStyle = root.color;
        ctx.fill();
    }
}
