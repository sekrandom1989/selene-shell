import QtQuick

QtObject {
    id: root

    property bool light: false
    property string schemeName: "static"

    property color surface: "#171514"
    property color surfaceContainerLowest: "#100e0d"
    property color surfaceContainerLow: "#1d1b19"
    property color surfaceContainer: "#262320"
    property color surfaceContainerHigh: "#302c28"
    property color surfaceContainerHighest: "#3a3531"

    property color m3onSurface: "#ece7e1"
    property color m3onSurfaceVariant: "#c7bfb6"
    property color outline: "#8f877e"
    property color outlineVariant: "#4a443e"

    property color primary: "#e5a887"
    property color m3onPrimary: "#2c1a10"
    property color primaryContainer: "#5d3a25"
    property color m3onPrimaryContainer: "#ffdcc8"

    property color secondary: "#d6c3b1"
    property color m3onSecondary: "#3a2d22"
    property color secondaryContainer: "#4a3b2e"
    property color m3onSecondaryContainer: "#f3e0d0"

    property color tertiary: "#e0cbb2"
    property color m3onTertiary: "#3a2e21"
    property color tertiaryContainer: "#4d3f31"
    property color m3onTertiaryContainer: "#f0e0cd"

    property color error: "#ffb4a8"
    property color m3onError: "#690005"
    property color errorContainer: "#5c1a12"
    property color m3onErrorContainer: "#ffdad3"

    property color scrim: "#000000"

    readonly property var roleMap: ({
            "primary": "primary",
            "onPrimary": "m3onPrimary",
            "primaryContainer": "primaryContainer",
            "onPrimaryContainer": "m3onPrimaryContainer",
            "secondary": "secondary",
            "onSecondary": "m3onSecondary",
            "secondaryContainer": "secondaryContainer",
            "onSecondaryContainer": "m3onSecondaryContainer",
            "tertiary": "tertiary",
            "onTertiary": "m3onTertiary",
            "tertiaryContainer": "tertiaryContainer",
            "onTertiaryContainer": "m3onTertiaryContainer",
            "error": "error",
            "onError": "m3onError",
            "errorContainer": "errorContainer",
            "onErrorContainer": "m3onErrorContainer",
            "surface": "surface",
            "surfaceContainerLowest": "surfaceContainerLowest",
            "surfaceContainerLow": "surfaceContainerLow",
            "surfaceContainer": "surfaceContainer",
            "surfaceContainerHigh": "surfaceContainerHigh",
            "surfaceContainerHighest": "surfaceContainerHighest",
            "onSurface": "m3onSurface",
            "onSurfaceVariant": "m3onSurfaceVariant",
            "outline": "outline",
            "outlineVariant": "outlineVariant",
            "scrim": "scrim"
        })

    function loadFromJson(text) {
        let data;
        try {
            data = JSON.parse(text);
        } catch (e) {
            return;
        }
        if (!data || !data.colours)
            return;

        for (const key in roleMap) {
            const v = data.colours[key];
            if (typeof v === "string" && v.length >= 6)
                root[roleMap[key]] = "#" + v.replace(/^#/, "");
        }

        root.light = data.mode === "light";
        root.schemeName = data.name || "dynamic";
    }
}
