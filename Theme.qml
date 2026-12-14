import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    readonly property M3Palette palette: M3Palette {}

    readonly property bool light: palette.light
    readonly property string schemeName: palette.schemeName

    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/selene/scheme.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.palette.loadFromJson(text())
    }

    readonly property color surface: palette.surface
    readonly property color surfaceContainerLowest: palette.surfaceContainerLowest
    readonly property color surfaceContainerLow: palette.surfaceContainerLow
    readonly property color surfaceContainer: palette.surfaceContainer
    readonly property color surfaceContainerHigh: palette.surfaceContainerHigh
    readonly property color surfaceContainerHighest: palette.surfaceContainerHighest

    readonly property color m3onSurface: palette.m3onSurface
    readonly property color m3onSurfaceVariant: palette.m3onSurfaceVariant
    readonly property color outline: palette.outline
    readonly property color outlineVariant: palette.outlineVariant

    readonly property color primary: palette.primary
    readonly property color m3onPrimary: palette.m3onPrimary
    readonly property color primaryContainer: palette.primaryContainer
    readonly property color m3onPrimaryContainer: palette.m3onPrimaryContainer

    readonly property color secondary: palette.secondary
    readonly property color m3onSecondary: palette.m3onSecondary
    readonly property color secondaryContainer: palette.secondaryContainer
    readonly property color m3onSecondaryContainer: palette.m3onSecondaryContainer

    readonly property color tertiary: palette.tertiary
    readonly property color tertiaryContainer: palette.tertiaryContainer
    readonly property color m3onTertiaryContainer: palette.m3onTertiaryContainer
    readonly property color error: palette.error
    readonly property color errorContainer: palette.errorContainer
    readonly property color m3onErrorContainer: palette.m3onErrorContainer
    readonly property color scrim: palette.scrim

    readonly property real hoverOpacity: 0.08
    readonly property real pressOpacity: 0.10
    readonly property real disabledOpacity: 0.38

    readonly property int borderThickness: 10
    readonly property int borderRounding: 25
    readonly property int borderSmoothing: 20

    readonly property int barInner: 40
    readonly property int barPadding: 10
    readonly property int barBand: barInner + 2 * barPadding
    readonly property int barSpacing: 12
    readonly property int barVPadding: 16

    readonly property int frameBorder: borderThickness
    readonly property int frameRadius: borderRounding
    readonly property int frameGap: 10
    readonly property int frameReserve: borderThickness

    readonly property int roundingXS: 4
    readonly property int roundingS: 8
    readonly property int roundingM: 12
    readonly property int roundingL: 16
    readonly property int roundingLI: 20
    readonly property int roundingXL: 28
    readonly property int roundingXLI: 32
    readonly property int roundingXXL: 48

    readonly property int paddingXS: 4
    readonly property int paddingS: 8
    readonly property int paddingM: 12
    readonly property int paddingL: 16
    readonly property int paddingXL: 28

    readonly property string fontFamily: "Rubik"
    readonly property string textFamily: fontFamily
    readonly property string monoFamily: fontFamily
    readonly property string iconFamily: "JetBrainsMono Nerd Font"

    readonly property int textBody: 16
    readonly property int textBodyMedium: 19
    readonly property int textLabel: 15
    readonly property int textTitle: 19
    readonly property int textTitleLarge: 29
    readonly property int textHeadline: 37

    readonly property int iconSmall: 20
    readonly property int iconMedium: 24
    readonly property int iconLarge: 32
    readonly property int iconExtraLarge: 48

    readonly property int durFast: 150
    readonly property int durDefault: 200
    readonly property int durSlow: 300
    readonly property int durSpatialFast: 350
    readonly property int durSpatial: 500
    readonly property int durSpatialSlow: 650
    readonly property int durEnter: 420
    readonly property int durExit: 240
    readonly property var easingEnter: [0.38, 1.21, 0.22, 1.0, 1, 1]
    readonly property var easingExit: [0.3, 0.0, 0.8, 0.15]

    readonly property var easingSpatialFast: [0.42, 1.67, 0.21, 0.9, 1, 1]
    readonly property var easingSpatial: [0.38, 1.21, 0.22, 1.0, 1, 1]
    readonly property var easingSpatialSlow: [0.39, 1.29, 0.35, 0.98, 1, 1]
    readonly property var easingEffectsFast: [0.31, 0.94, 0.34, 1.0, 1, 1]
    readonly property var easingEffects: [0.34, 0.8, 0.34, 1.0, 1, 1]
    readonly property var easingEffectsSlow: [0.34, 0.88, 0.34, 1.0, 1, 1]
    readonly property var easingStandard: [0.2, 0.0, 0.0, 1.0, 1, 1]
    readonly property var easingStandardAccel: [0.3, 0.0, 1.0, 1.0, 1, 1]
    readonly property var easingStandardDecel: [0.0, 0.0, 0.0, 1.0, 1, 1]
    readonly property var easingEmphasized: [0.05, 0.0, 0.1333, 0.06, 0.1667, 0.4, 0.2083, 0.82, 0.25, 1.0, 1.0, 1.0]

    readonly property color shellSurface: surface
    readonly property color fg: m3onSurface
    readonly property color variant: m3onSurfaceVariant
    readonly property color accent: primary
    readonly property color accentText: m3onPrimary
    readonly property color barBg: surface
    readonly property color container: surfaceContainer
    readonly property color containerHigh: surfaceContainerHigh
    readonly property color surfaceAlt: surfaceContainerLow
    readonly property color surfaceHigh: surfaceContainerHigh
    readonly property color border: outlineVariant
    readonly property color track: Qt.rgba(1, 1, 1, 0.16)
    readonly property color hover: Qt.rgba(1, 1, 1, hoverOpacity)
    readonly property color hoverActive: Qt.rgba(0.898, 0.659, 0.529, 0.18)
    readonly property color activeTint: hoverActive
    readonly property int panelRadius: roundingXL
    readonly property int cardRadius: roundingL
    readonly property int itemRadius: roundingS
    readonly property int itemSize: barInner
    readonly property int textXL: iconMedium
    readonly property int textL: textBody
    readonly property int textM: textLabel
    readonly property int textS: 13

    readonly property string iconArtix: String.fromCodePoint(0xF31E)
    readonly property string iconArch: String.fromCodePoint(0xF08C7)
    readonly property string iconMoon: String.fromCodePoint(0xF0F67)
    readonly property string iconLauncher: iconMoon
    readonly property string iconPower: String.fromCodePoint(0xF0425)
    readonly property string iconDashboard: String.fromCodePoint(0xF056E)
    readonly property string iconDashboardOutline: String.fromCodePoint(0xF056D)
    readonly property string iconMedia: String.fromCodePoint(0xF0CB8)
    readonly property string iconMusicNote: String.fromCodePoint(0xF0387)
    readonly property string iconPerformance: String.fromCodePoint(0xF04C5)
    readonly property string iconWeather: String.fromCodePoint(0xF0590)
    readonly property string iconCloud: String.fromCodePoint(0xF0590)
    readonly property string iconWifi: String.fromCodePoint(0xF05A9)
    readonly property string iconWifiOff: String.fromCodePoint(0xF05AA)
    readonly property string iconEthernet: String.fromCodePoint(0xF0200)
    readonly property string iconVolumeHigh: String.fromCodePoint(0xF057E)
    readonly property string iconVolumeLow: String.fromCodePoint(0xF057F)
    readonly property string iconVolumeMute: String.fromCodePoint(0xF0581)
    readonly property string iconPrev: String.fromCodePoint(0xF04AE)
    readonly property string iconNext: String.fromCodePoint(0xF04AD)
    readonly property string iconPlay: String.fromCodePoint(0xF040A)
    readonly property string iconPause: String.fromCodePoint(0xF03E4)
    readonly property string iconCalendar: String.fromCodePoint(0xF00ED)
    readonly property string iconAccount: String.fromCodePoint(0xF0004)
    readonly property string iconAccountEdit: String.fromCodePoint(0xF06BC)
    readonly property string iconPencil: String.fromCodePoint(0xF03EB)
    readonly property string iconWindow: String.fromCodePoint(0xF05AE)
    readonly property string iconChevronLeft: String.fromCodePoint(0xF0141)
    readonly property string iconChevronRight: String.fromCodePoint(0xF0142)
    readonly property string iconCpu: String.fromCodePoint(0xF035B)
    readonly property string iconRam: String.fromCodePoint(0xF08AE)
    readonly property string iconDisk: String.fromCodePoint(0xF02CA)
    readonly property string iconClockUp: String.fromCodePoint(0xF0954)
    readonly property string iconGauge: String.fromCodePoint(0xF04C5)
    readonly property string iconSun: String.fromCodePoint(0xF0599)
    readonly property string iconThermometer: String.fromCodePoint(0xF050F)
    readonly property string iconWallpaper: String.fromCodePoint(0xF0E09)
    readonly property string iconShuffle: String.fromCodePoint(0xF049D)
    readonly property string iconRepeat: String.fromCodePoint(0xF0456)
    readonly property string iconRepeatOne: String.fromCodePoint(0xF0457)
    readonly property string iconCheck: String.fromCodePoint(0xF012C)
    readonly property string iconBattery: String.fromCodePoint(0xF0079)
    readonly property string iconLock: String.fromCodePoint(0xF033E)
    readonly property string iconSearch: String.fromCodePoint(0xF0349)
    readonly property string iconClipboard: String.fromCodePoint(0xF0C9A)
    readonly property string iconDelete: String.fromCodePoint(0xF01B4)
    readonly property string iconClose: String.fromCodePoint(0xF0156)
    readonly property string iconBell: String.fromCodePoint(0xF009A)
    readonly property string iconInfo: String.fromCodePoint(0xF02FD)
    readonly property string iconLogout: String.fromCodePoint(0xF0343)
    readonly property string iconSleep: String.fromCodePoint(0xF0904)
    readonly property string iconRestart: String.fromCodePoint(0xF0709)
    readonly property string iconHibernate: String.fromCodePoint(0xF01DA)
    readonly property string iconMic: String.fromCodePoint(0xF036C)
    readonly property string iconMicOff: String.fromCodePoint(0xF036D)
}
