import QtQuick

Rectangle {
    id: root
    property var theme
    default property alias content: inner.data

    radius: theme ? theme.roundingXL : 28
    color: theme ? theme.surfaceContainer : "#1e1c1b"
    border.width: 1
    border.color: theme ? Qt.rgba(theme.outline.r, theme.outline.g, theme.outline.b, 0.15) : "transparent"
    clip: true

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: 16
    }
}
