import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components
import "../../services/BackgroundLayout.js" as BackgroundLayout

// Places the mirrored audio visualiser along the bottom of the frame cutout
// and owns the background cava subscription while it is enabled and visible.
Item {
    id: root

    readonly property string windowScreenName: root.screen ? root.screen.name : ""
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    required property ShellScreen screen
    property var cutout: null

    readonly property string owner: "background:" + (root.screen ? root.screen.name : "")

    readonly property real spacingValue: {
        const value = Number(screenCfg.background.visualiser.spacing);
        return Number.isFinite(value) ? Math.max(0, value) : 1;
    }
    readonly property real roundingValue: {
        const value = Number(screenCfg.background.visualiser.rounding);
        return Number.isFinite(value) ? Math.max(0, value) : 1;
    }

    function finiteOr(value, fallback): real {
        const number = Number(value);
        return Number.isFinite(number) ? number : fallback;
    }

    readonly property real cutoutX: root.finiteOr(root.cutout ? root.cutout.x : 0, 0)
    readonly property real cutoutY: root.finiteOr(root.cutout ? root.cutout.y : 0, 0)
    readonly property real cutoutWidth: Math.max(0, root.finiteOr(root.cutout ? root.cutout.width : 0, 0))
    readonly property real cutoutHeight: Math.max(0, root.finiteOr(root.cutout ? root.cutout.height : 0, 0))

    readonly property bool shouldBeActive: BackgroundLayout.visualiserShouldShow(
        screenCfg.background.enabled && screenCfg.background.visualiser.enabled,
        screenCfg.background.visualiser.autoHide,
        Hypr.monitorFor(root.screen)?.activeWorkspace
    )

    function sync(): void {
        if (root.shouldBeActive)
            Audio.cava.acquire(root.owner);
        else
            Audio.cava.release(root.owner);
    }

    onShouldBeActiveChanged: root.sync()
    Component.onCompleted: root.sync()
    Component.onDestruction: Audio.cava.release(root.owner)

    opacity: root.shouldBeActive ? 1 : 0

    Behavior on opacity {
        Anim { type: Anim.DefaultEffects }
    }

    transform: Translate {
        y: root.shouldBeActive ? 0 : root.cutoutHeight * 0.2
        Behavior on y {
            Anim { type: Anim.DefaultSpatial }
        }
    }

    VisualiserBars {
        id: visualiser

        x: root.cutoutX + 4 * root.spacingValue
        y: root.cutoutY
        width: Math.max(0, root.cutoutWidth - 4 * root.spacingValue)
        height: root.cutoutHeight

        values: Audio.cava.values
        primaryColor: Qt.alpha(Colors.primary, 0.7)
        secondaryColor: Qt.alpha(Colors.inverse_primary, 0.7)
        rounding: screenTokens.radii.medium * root.roundingValue
        spacing: 4 * root.spacingValue
        centerGap: screenCfg.background.visualiser.centerGap
        active: root.shouldBeActive && root.opacity > 0.01
        animationDuration: Appearance.anim.defaultEffects
    }
}
