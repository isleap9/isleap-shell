pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Design tokens: radii, spacing, typography, motion and fallback colors.
// Colors.qml overrides the palette with matugen output when available.
Singleton {
    id: root

    // Fallback Material 3 dark palette (seed: violet wallpaper, section 4).
    readonly property QtObject fallback: QtObject {
        readonly property color primary: "#D0BCFF"
        readonly property color on_primary: "#381E72"
        readonly property color primary_container: "#4F378B"
        readonly property color on_primary_container: "#EADDFF"

        readonly property color secondary: "#CCC2DC"
        readonly property color on_secondary: "#332D41"
        readonly property color secondary_container: "#4A4458"
        readonly property color on_secondary_container: "#E8DEF8"

        readonly property color tertiary: "#EFB8C8"
        readonly property color on_tertiary: "#492532"
        readonly property color tertiary_container: "#633B48"
        readonly property color on_tertiary_container: "#FFD8E4"

        readonly property color error: "#F2B8B5"
        readonly property color on_error: "#601410"
        readonly property color error_container: "#8C1D18"
        readonly property color on_error_container: "#F9DEDC"

        readonly property color surface: "#141218"
        readonly property color surface_dim: "#141218"
        readonly property color surface_bright: "#3B383E"
        readonly property color surface_container_lowest: "#0F0D13"
        readonly property color surface_container_low: "#1D1B20"
        readonly property color surface_container: "#211F26"
        readonly property color surface_container_high: "#2B2930"
        readonly property color surface_container_highest: "#36343B"

        readonly property color on_surface: "#E6E0E9"
        readonly property color on_surface_variant: "#CAC4D0"
        readonly property color outline: "#938F99"
        readonly property color outline_variant: "#49454F"

        readonly property color inverse_surface: "#E6E0E9"
        readonly property color inverse_on_surface: "#322F35"
        readonly property color inverse_primary: "#6750A4"
        readonly property color scrim: "#000000"
        readonly property color shadow: "#000000"
    }

    readonly property QtObject radii: QtObject {
        readonly property int iconHover: 14
        readonly property int small: 12
        readonly property int medium: 16
        readonly property int card: 24
        readonly property int cardLarge: 28
        readonly property int drawer: 36
        readonly property int flare: 28
        readonly property int frame: Config.appearance.frameRadius
    }

    readonly property QtObject spacing: QtObject {
        readonly property int xs: 4
        readonly property int sm: 8
        readonly property int md: 12
        readonly property int lg: 16
        readonly property int xl: 24
        readonly property int xxl: 32
    }

    readonly property QtObject fonts: QtObject {
        readonly property string ui: Config.appearance.fontUi
        readonly property string mono: Config.appearance.fontMono
        readonly property int body: 14
        readonly property int secondary: 13
        readonly property int caption: 12
        readonly property int sectionTitle: 16
        readonly property int pageTitle: 28
        readonly property int clock: 168
        readonly property int terminal: 14
        readonly property int weightLight: Font.Light
        readonly property int weightRegular: Font.Normal
        readonly property int weightMedium: Font.Medium
    }

    // All durations are multiplied by Config.appearance.animScale (0 disables).
    readonly property QtObject anim: QtObject {
        readonly property real scale: Math.max(0, Config.appearance.animScale)
        readonly property int standard: Math.round(200 * scale)
        readonly property int emphasized: Math.round(400 * scale)
        readonly property int hover: Math.round(150 * scale)
        readonly property int switchThumb: Math.round(300 * scale)

        // Expressive motion set used by the dashboard (matches Caelestia's
        // token values): spatial curves overshoot slightly, effects fade.
        readonly property int standardSmall: Math.round(200 * scale)
        readonly property int standardNormal: Math.round(400 * scale)
        readonly property int standardLarge: Math.round(600 * scale)
        readonly property int standardExtraLarge: Math.round(1000 * scale)
        readonly property int fastSpatial: Math.round(350 * scale)
        readonly property int defaultSpatial: Math.round(500 * scale)
        readonly property int slowSpatial: Math.round(650 * scale)
        readonly property int fastEffects: Math.round(150 * scale)
        readonly property int defaultEffects: Math.round(200 * scale)
        readonly property int slowEffects: Math.round(300 * scale)
        readonly property var fastSpatialCurve: [0.42, 1.67, 0.21, 0.9, 1, 1]
        readonly property var defaultSpatialCurve: [0.38, 1.21, 0.22, 1, 1, 1]
        readonly property var slowSpatialCurve: [0.39, 1.29, 0.35, 0.98, 1, 1]
        readonly property var fastEffectsCurve: [0.31, 0.94, 0.34, 1, 1, 1]
        readonly property var defaultEffectsCurve: [0.34, 0.8, 0.34, 1, 1, 1]
        readonly property var slowEffectsCurve: [0.34, 0.88, 0.34, 1, 1, 1]

        // Curves are chosen by Config.appearance.curvePreset and expressed as
        // cubic-bezier control points for Easing.BezierSpline. Qt requires the
        // points as [c1x, c1y, c2x, c2y, endx, endy] with the last point (1,1);
        // a four-value CSS-style list is ignored and falls back to linear.
        readonly property string curvePreset: Config.appearance.curvePreset || "material"
        readonly property var standardCurve: {
            switch (curvePreset) {
            case "smooth":
                return [0.4, 0, 0.2, 1, 1, 1];
            case "snappy":
                return [0.15, 0.85, 0.3, 1, 1, 1];
            case "linear":
                return [0, 0, 1, 1, 1, 1];
            default:
                return [0.2, 0, 0, 1, 1, 1];
            }
        }
        readonly property var emphasizedCurve: {
            switch (curvePreset) {
            case "smooth":
                return [0.4, 0, 0.2, 1, 1, 1];
            case "snappy":
                return [0.1, 0.9, 0.2, 1, 1, 1];
            case "linear":
                return [0, 0, 1, 1, 1, 1];
            default:
                return [0.05, 0.7, 0.1, 1, 1, 1];
            }
        }
    }
}
