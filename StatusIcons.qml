import QtQuick

Rectangle {
    id: root
    property var theme

    signal popoutRequested(string name, real centerY)
    signal popoutHover(string name, real centerY, bool hovered)

    implicitWidth: theme ? theme.barInner : 40
    implicitHeight: column.implicitHeight + 16
    radius: width / 2
    color: theme ? theme.surfaceContainer : "#262320"
    Behavior on color { ColorAnimation { duration: 300 } }

    Column {
        id: column
        anchors.centerIn: parent
        spacing: 2

        Network {
            id: net
            theme: root.theme
            moduleHeight: 26
            glyphSize: 20
            glyphColor: root.theme ? root.theme.secondary : "#cccccc"
            onClicked: root.popoutRequested("network", net.mapToItem(null, net.width / 2, net.height / 2).y)
            onHoverChanged: hovered => root.popoutHover("network", net.mapToItem(null, net.width / 2, net.height / 2).y, hovered)
        }

        Audio {
            id: audio
            theme: root.theme
            moduleHeight: 26
            glyphSize: 20
            glyphColor: root.theme ? root.theme.secondary : "#cccccc"
            onClicked: root.popoutRequested("audio", audio.mapToItem(null, audio.width / 2, audio.height / 2).y)
            onHoverChanged: hovered => root.popoutHover("audio", audio.mapToItem(null, audio.width / 2, audio.height / 2).y, hovered)
        }

        Battery {
            id: battery
            theme: root.theme
            moduleWidth: root.theme ? root.theme.barInner : 40
            moduleHeight: 26
            glyphSize: 20
            glyphColor: root.theme ? root.theme.secondary : "#cccccc"
            onClicked: root.popoutRequested("battery", battery.mapToItem(null, battery.width / 2, battery.height / 2).y)
            onHoverChanged: hovered => root.popoutHover("battery", battery.mapToItem(null, battery.width / 2, battery.height / 2).y, hovered)
        }
    }
}
