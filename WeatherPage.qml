import QtQuick

Item {
    id: root

    property var theme
    property var weather

    implicitWidth: 961
    implicitHeight: 374

    readonly property var wx: weather
    readonly property bool ready: weather ? weather.ready : false
    readonly property color cardColor: theme ? theme.surfaceContainerHigh : "#302c28"

    Column {
        id: layout

        anchors.fill: parent
        spacing: 8

        Row {
            id: header

            width: parent.width
            height: 38

            Column {
                id: leftBlock

                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Text {
                    text: root.ready ? (root.wx.area || "Weather") : "Weather"
                    color: root.theme ? root.theme.m3onSurface : "#ece7e1"
                    font.family: root.theme ? root.theme.textFamily : "sans"
                    font.pixelSize: 26
                    font.weight: Font.DemiBold
                }

                Text {
                    text: root.wx ? root.wx.dateLabel : ""
                    color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                    font.family: root.theme ? root.theme.textFamily : "sans"
                    font.pixelSize: 12
                }
            }

            Item {
                width: Math.max(0, parent.width - leftBlock.width - stats.width)
                height: 1
            }

            Row {
                id: stats

                anchors.verticalCenter: parent.verticalCenter
                spacing: 20

                Repeater {
                    model: [
                        { "icon": String.fromCodePoint(0xF059C), "label": "Sunrise", "value": (root.wx && root.wx.ready) ? root.wx.sunrise : "--:--" },
                        { "icon": String.fromCodePoint(0xF059A), "label": "Sunset", "value": (root.wx && root.wx.ready) ? root.wx.sunset : "--:--" }
                    ]

                    delegate: Row {
                        required property var modelData

                        spacing: 8

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.icon
                            font.family: root.theme ? root.theme.iconFamily : "monospace"
                            font.pixelSize: 26
                            renderType: Text.NativeRendering
                            color: root.theme ? root.theme.tertiary : "#c9a227"
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter

                            Text {
                                text: modelData.label
                                color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                                font.family: root.theme ? root.theme.textFamily : "sans"
                                font.pixelSize: 11
                            }

                            Text {
                                text: modelData.value
                                color: root.theme ? root.theme.m3onSurface : "#ece7e1"
                                font.family: root.theme ? root.theme.textFamily : "sans"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: bigCard

            width: parent.width
            height: 106
            radius: 40
            color: root.cardColor

            Row {
                anchors.centerIn: parent
                spacing: 20

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.wx ? root.wx.glyph : ""
                    font.family: root.theme ? root.theme.iconFamily : "monospace"
                    font.pixelSize: 84
                    renderType: Text.NativeRendering
                    color: root.theme ? root.theme.secondary : "#c9a227"
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: -6

                    Text {
                        text: root.ready ? root.wx.temp : "--"
                        color: root.theme ? root.theme.primary : "#e5a887"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 46
                        font.weight: Font.Medium
                    }

                    Text {
                        text: root.ready ? root.wx.description : "No data"
                        color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                        font.family: root.theme ? root.theme.textFamily : "sans"
                        font.pixelSize: 14
                        leftPadding: 2
                    }
                }
            }
        }

        Row {
            id: details

            width: parent.width
            height: 52
            spacing: 10

            Repeater {
                model: [
                    { "icon": String.fromCodePoint(0xF058C), "label": "Humidity",
                      "value": (root.wx && root.wx.ready) ? root.wx.humidity + "%" : "--",
                      "col": root.theme ? root.theme.secondary : "#c9a227" },
                    { "icon": root.theme ? root.theme.iconThermometer : "", "label": "Feels like",
                      "value": (root.wx && root.wx.ready) ? Math.round(root.wx.feelsLike) + "°" : "--",
                      "col": root.theme ? root.theme.primary : "#e5a887" },
                    { "icon": String.fromCodePoint(0xF0596), "label": "Wind",
                      "value": (root.wx && root.wx.ready) ? Math.round(root.wx.wind) + " km/h" : "--",
                      "col": root.theme ? root.theme.tertiary : "#c9a227" }
                ]

                delegate: Rectangle {
                    required property var modelData

                    width: (details.width - details.spacing * 2) / 3
                    height: details.height
                    radius: 14
                    color: root.cardColor

                    Row {
                        anchors.centerIn: parent
                        spacing: 12

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.icon
                            font.family: root.theme ? root.theme.iconFamily : "monospace"
                            font.pixelSize: 24
                            renderType: Text.NativeRendering
                            color: modelData.col
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter

                            Text {
                                text: modelData.label
                                color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                                font.family: root.theme ? root.theme.textFamily : "sans"
                                font.pixelSize: 11
                                opacity: 0.75
                            }

                            Text {
                                text: modelData.value
                                color: root.theme ? root.theme.m3onSurface : "#ece7e1"
                                font.family: root.theme ? root.theme.textFamily : "sans"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }
            }
        }

        Text {
            text: "7-day forecast"
            color: root.theme ? root.theme.m3onSurface : "#ece7e1"
            font.family: root.theme ? root.theme.textFamily : "sans"
            font.pixelSize: 14
            font.weight: Font.DemiBold
            leftPadding: 4
        }

        Row {
            id: forecast

            width: parent.width
            height: 120
            spacing: 8

            Repeater {
                model: (root.wx && root.wx.forecast) ? root.wx.forecast : []

                delegate: Rectangle {
                    required property var modelData

                    width: (forecast.width - forecast.spacing * 6) / 7
                    height: forecast.height
                    radius: 18
                    color: root.cardColor

                    Column {
                        anchors.centerIn: parent
                        spacing: 2

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.day
                            color: root.theme ? root.theme.primary : "#e5a887"
                            font.family: root.theme ? root.theme.textFamily : "sans"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.label
                            color: root.theme ? root.theme.m3onSurfaceVariant : "#c7bfb6"
                            font.family: root.theme ? root.theme.textFamily : "sans"
                            font.pixelSize: 11
                            opacity: 0.7
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.wx ? root.wx.iconFor(modelData.code) : ""
                            font.family: root.theme ? root.theme.iconFamily : "monospace"
                            font.pixelSize: 30
                            renderType: Text.NativeRendering
                            color: root.theme ? root.theme.secondary : "#c9a227"
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.min + "° / " + modelData.max + "°"
                            color: root.theme ? root.theme.tertiary : "#c9a227"
                            font.family: root.theme ? root.theme.textFamily : "sans"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }
}
