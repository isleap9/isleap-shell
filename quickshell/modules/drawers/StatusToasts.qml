pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "../../services/NotifGrouping.js" as NotifGrouping
import "../../services/UtilitiesHelpers.js" as UtilitiesHelpers

// Always-available shell status toast stack (Toaster.toasts), anchored to the
// bottom-right of the focused screen's cutout, lifted above bottom panels.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    anchors.fill: parent

    property real cutoutLeft: 0
    property real cutoutTop: 0
    property real cutoutRight: 0
    property real cutoutBottom: 0
    property bool screenFocused: true
    property real bottomLift: 0

    readonly property bool fullscreenActive: Hypr.hasFullscreenWindow(Hypr.focusedMonitor)

    readonly property var filteredEntries: {
        const source = Array.from(Toaster.toasts || []);
        return source.filter(entry => entry && NotifGrouping.shouldShowToasterToast({
            type: entry.type,
            fullscreenActive: root.fullscreenActive,
            mode: screenCfg.utilities.toasts.fullscreen
        }));
    }
    readonly property var visibleEntries: UtilitiesHelpers.limitToasts(
        root.filteredEntries,
        screenCfg.utilities.maxToasts
    )
    readonly property real panelWidth: Math.min(406, Math.max(0, root.cutoutRight - root.cutoutLeft - 24))
    readonly property real bottomY: root.cutoutBottom - 12 - Math.max(0, root.bottomLift)
    readonly property bool showing: root.screenFocused && root.visibleEntries.length > 0 && root.panelWidth > 0 && list.height > 0

    readonly property real maskX: root.showing ? list.x : 0
    readonly property real maskY: root.showing ? list.y : 0
    readonly property real maskWidth: root.showing ? list.width : 0
    readonly property real maskHeight: root.showing ? list.height : 0

    visible: root.screenFocused && root.visibleEntries.length > 0

    ListView {
        id: list

        x: root.cutoutRight - 12 - root.panelWidth
        y: root.bottomY - height
        width: root.panelWidth
        height: Math.min(Math.max(0, root.bottomY - root.cutoutTop), list.contentHeight)
        visible: root.showing
        model: root.visibleEntries
        orientation: Qt.Vertical
        verticalLayoutDirection: ListView.BottomToTop
        spacing: 8
        interactive: false
        clip: false
        boundsBehavior: Flickable.StopAtBounds
        z: 1

        Behavior on height {
            Anim {
                type: Anim.DefaultSpatial
            }
        }

        add: Transition {
            Anim {
                property: "opacity"
                from: 0
                to: 1
                type: Anim.DefaultEffects
            }
            Anim {
                property: "scale"
                from: 0.92
                to: 1
                type: Anim.DefaultSpatial
            }
        }
        remove: Transition {
            Anim {
                property: "opacity"
                to: 0
                type: Anim.DefaultEffects
            }
        }
        move: Transition {
            Anim {
                property: "y"
                type: Anim.DefaultSpatial
            }
        }
        displaced: Transition {
            Anim {
                property: "y"
                type: Anim.DefaultSpatial
            }
        }

        delegate: StatusToastCard {
            required property var modelData

            width: list.width
            entry: modelData
        }
    }

    // Subtle frame-colored tray behind the card stack so tonal cards stand
    // apart from the desktop behind the cutout.
    StyledRect {
        visible: root.showing
        anchors.fill: list
        anchors.margins: -4
        radius: screenTokens.radii.medium + 4
        color: Colors.surface
        opacity: 0.92
        z: -1
    }
}
