import QtQuick

Item {
    id: root
    property var theme
    property string glyph: ""
    property int glyphSize: 20
    property color glyphColor: theme ? theme.m3onSurfaceVariant : "#cccccc"
    property color activeColor: theme ? theme.primary : "#ffffff"
    property bool active: false
    property bool interactive: true
    property int moduleWidth: theme ? theme.barInner : 40
    property int moduleHeight: 30

    signal clicked()
    signal scrolled(int direction)
    signal hoverChanged(bool hovered)

    implicitWidth: moduleWidth
    implicitHeight: moduleHeight

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.active ? root.activeColor : (root.theme ? root.theme.m3onSurface : "#ffffff")
        opacity: !root.interactive ? 0
               : mouse.pressed ? (root.theme ? root.theme.pressOpacity : 0.1)
               : mouse.containsMouse ? (root.theme ? root.theme.hoverOpacity : 0.08)
               : root.active ? 0.16 : 0
        Behavior on opacity {
            NumberAnimation { duration: root.theme ? root.theme.durDefault : 200; easing.bezierCurve: [0.34, 0.8, 0.34, 1.0] }
        }
    }

    Text {
        anchors.centerIn: parent
        text: root.glyph
        font.family: root.theme ? root.theme.iconFamily : "monospace"
        font.pixelSize: root.glyphSize
        renderType: Text.NativeRendering
        color: root.active ? (root.theme ? root.theme.m3onPrimary : "#000000") : root.glyphColor
        Behavior on color {
            ColorAnimation { duration: root.theme ? root.theme.durSlow : 300 }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
        onContainsMouseChanged: root.hoverChanged(containsMouse)
        onWheel: wheel => {
            root.scrolled(wheel.angleDelta.y > 0 ? 1 : -1);
            wheel.accepted = true;
        }
    }
}
