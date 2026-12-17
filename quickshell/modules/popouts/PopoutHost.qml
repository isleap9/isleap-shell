import QtQuick
import qs.components
import qs.config
import qs.services
import "windowinfo"
import "../../services/PopoutGeometry.js" as Geometry

// Per-screen floating popout layer: one surface-container card anchored next
// to the bar edge, plus the detached window-info scrim. Its mask region is
// added to the frame window so only the card accepts pointer input.
Item {
    id: root

    anchors.fill: parent
    z: 30

    property string screenName: ""
    property string displayedName: ""
    property real presence: root.activeHere && !root.detached ? 1 : 0

    readonly property bool activeHere: Popouts.screenName === root.screenName
        && (Popouts.currentName !== "" || Popouts.detachedMode !== "")
    readonly property bool detached: root.activeHere && Popouts.detachedMode === "winfo"
    readonly property real contentWidth: contentLoader.item ? contentLoader.item.implicitWidth : 0
    readonly property real contentHeight: contentLoader.item ? contentLoader.item.implicitHeight : 0
    readonly property real cardW: root.contentWidth > 0 ? root.contentWidth + 32 : 0
    readonly property real cardH: root.contentHeight > 0 ? root.contentHeight + 32 : 0
    readonly property real winfoWidth: winfoLoader.item ? winfoLoader.item.implicitWidth : 0
    readonly property real winfoHeight: winfoLoader.item ? winfoLoader.item.implicitHeight : 0
    readonly property var winfoRect: Geometry.centered({
        width: root.width,
        height: root.height,
        itemWidth: root.winfoWidth,
        itemHeight: root.winfoHeight
    })
    readonly property var placed: Geometry.place({
        width: root.width,
        height: root.height,
        edge: Config.bar.edge,
        barThickness: Config.bar.thickness,
        frameThickness: Config.appearance.frameThickness,
        cardWidth: root.cardW,
        cardHeight: root.cardH,
        anchorX: Popouts.anchorX,
        anchorY: Popouts.anchorY,
        margin: 12
    })
    readonly property real slideOffset: (1 - root.presence) * 12

    readonly property real maskX: root.activeHere
        ? (root.detached ? root.winfoRect.x : (root.cardW > 0 ? root.placed.x : 0)) : 0
    readonly property real maskY: root.activeHere
        ? (root.detached ? root.winfoRect.y : (root.cardW > 0 ? root.placed.y : 0)) : 0
    readonly property real maskWidth: root.activeHere
        ? (root.detached ? root.winfoRect.width : (root.cardW > 0 ? root.placed.width : 0)) : 0
    readonly property real maskHeight: root.activeHere
        ? (root.detached ? root.winfoRect.height : (root.cardW > 0 ? root.placed.height : 0)) : 0

    readonly property var currentComp: {
        switch (root.displayedName) {
        case "lockstatus":
            return lockstatusComp;
        case "audio":
            return audioComp;
        case "activewindow":
            return activewindowComp;
        case "network":
            return networkComp;
        case "wirelesspassword":
            return wirelesspasswordComp;
        case "bluetooth":
            return bluetoothComp;
        case "battery":
            return batteryComp;
        case "kblayout":
            return kblayoutComp;
        case "traymenu":
            return traymenuComp;
        default:
            return null;
        }
    }

    function syncDisplayed(): void {
        if (!root.activeHere || Popouts.detachedMode === "winfo")
            return;
        root.displayedName = Popouts.currentName;
    }

    function focusKeyboard(): void {
        if (!root.activeHere || !Popouts.needsKeyboard)
            return;
        if (root.displayedName === "wirelesspassword")
            return;
        Qt.callLater(() => popoutFocus.forceActiveFocus());
    }

    function handleEscape(): void {
        if (Popouts.detachedMode === "winfo") {
            Popouts.close();
            return;
        }
        const item = contentLoader.item;
        if (item && typeof item.handleEscape === "function" && item.handleEscape())
            return;
        Popouts.close();
    }

    opacity: root.activeHere ? 1 : 0
    visible: opacity > 0.001
    enabled: root.activeHere

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    Behavior on presence {
        Anim {
            type: Anim.DefaultSpatial
        }
    }

    onActiveHereChanged: {
        if (root.activeHere) {
            root.syncDisplayed();
            root.focusKeyboard();
        }
    }

    Connections {
        target: Popouts

        function onCurrentNameChanged() {
            root.syncDisplayed();
            root.focusKeyboard();
        }

        function onDetachedModeChanged() {
            root.syncDisplayed();
            root.focusKeyboard();
        }

        function onNeedsKeyboardChanged() {
            root.focusKeyboard();
        }
    }

    Item {
        id: card

        visible: root.activeHere && root.displayedName !== "" && Popouts.detachedMode !== "winfo" && root.cardW > 0 && root.cardH > 0

        x: root.placed.x + (Config.bar.edge === "left" ? root.slideOffset
            : Config.bar.edge === "right" ? -root.slideOffset : 0)
        y: root.placed.y + (Config.bar.edge === "top" ? root.slideOffset
            : Config.bar.edge === "bottom" ? -root.slideOffset : 0)
        width: root.placed.width
        height: root.placed.height
        opacity: root.presence

        Behavior on x {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
        Behavior on y {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
        Behavior on width {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
        Behavior on height {
            Anim {
                type: Anim.DefaultSpatial
            }
        }

        HoverHandler {
            id: cardHover
            enabled: root.activeHere && !root.detached
            onHoveredChanged: Popouts.cardHovered(hovered)
        }

        StyledRect {
            anchors.fill: parent
            radius: Appearance.radii.cardLarge
            color: Colors.surface_container
        }

        Loader {
            id: contentLoader

            x: 16
            y: 16
            width: root.contentWidth
            height: root.contentHeight
            sourceComponent: root.currentComp
        }
    }

    Rectangle {
        id: detachedScrim

        anchors.fill: parent
        color: Qt.alpha(Colors.scrim, 0.5)
        opacity: root.detached ? 1 : 0
        visible: opacity > 0.001

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    Loader {
        id: winfoLoader

        active: Popouts.detachedMode === "winfo"
        sourceComponent: winfoComp
        x: root.winfoRect.x
        y: root.winfoRect.y
        width: root.winfoRect.width
        height: root.winfoRect.height
        opacity: root.detached ? 1 : 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    FocusScope {
        id: popoutFocus

        anchors.fill: parent
        focus: root.activeHere && Popouts.needsKeyboard

        Keys.onEscapePressed: event => {
            root.handleEscape();
            event.accepted = true;
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Backspace && root.displayedName === "traymenu"
                && contentLoader.item && typeof contentLoader.item.handleBackspace === "function"
                && contentLoader.item.handleBackspace())
                event.accepted = true;
        }
    }

    Component {
        id: lockstatusComp
        LockStatusPopout {}
    }

    Component {
        id: audioComp
        AudioPopout {}
    }

    Component {
        id: activewindowComp
        ActiveWindowPopout {}
    }

    Component {
        id: networkComp
        NetworkPopout {}
    }

    Component {
        id: wirelesspasswordComp
        WirelessPasswordPopout {}
    }

    Component {
        id: bluetoothComp
        BluetoothPopout {}
    }

    Component {
        id: batteryComp
        BatteryPopout {}
    }

    Component {
        id: kblayoutComp
        KbLayoutPopout {}
    }

    Component {
        id: traymenuComp
        TrayMenuPopout {}
    }

    Component {
        id: winfoComp
        WindowInfo {
            client: Hypr.activeToplevel
            availableHeight: root.height
            screenWidth: root.width
            screenHeight: root.height
        }
    }
}
