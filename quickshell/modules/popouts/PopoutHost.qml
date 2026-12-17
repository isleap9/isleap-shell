import QtQuick
import qs.components
import qs.config
import qs.services
import "windowinfo"
import "../../services/PopoutGeometry.js" as Geometry
import "../../services/PopoutHelpers.js" as Helpers
// Per-screen popout layer: one surface-colored extension attached to the bar
// edge with concave flares and an inset surface-container card, plus the
// detached window-info scrim. Its mask region is added to the frame window.
Item {
    id: root
    readonly property string windowScreenName: root.screenName
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    anchors.fill: parent
    z: 30
    property string screenName: ""
    property string displayedName: ""
    property bool closing: false
    property bool closingDetached: false
    property bool detachedShown: false
    property real presence: root.activeHere && !root.detached ? 1 : 0
    readonly property bool activeHere: Popouts.screenName === root.screenName
        && (Popouts.currentName !== "" || Popouts.detachedMode !== "")
    readonly property bool detached: root.activeHere && Popouts.detachedMode === "winfo"
    readonly property bool showCard: root.displayedName !== "" && root.shellW > 0 && root.shellH > 0
        && (root.activeHere ? Popouts.detachedMode !== "winfo" : (root.closing && !root.closingDetached))
    readonly property real contentWidth: Helpers.popoutWidth(root.displayedName)
    readonly property real contentHeight: contentLoader.item ? contentLoader.item.implicitHeight : 0
    readonly property real cardW: root.contentWidth > 0 ? root.contentWidth + 32 : 0
    readonly property real cardH: root.contentHeight > 0 ? root.contentHeight + 32 : 0
    readonly property real shellW: root.cardW > 0 ? root.cardW + 24 : 0
    readonly property real shellH: root.cardH > 0 ? root.cardH + 24 : 0
    readonly property real winfoWidth: winfoLoader.item ? winfoLoader.item.implicitWidth : 0
    readonly property real winfoHeight: winfoLoader.item ? winfoLoader.item.implicitHeight : 0
    readonly property var winfoRect: Geometry.centered({
        width: root.width, height: root.height, itemWidth: root.winfoWidth, itemHeight: root.winfoHeight
    })
    readonly property var placed: Geometry.place({
        width: root.width, height: root.height, edge: screenCfg.bar.edge,
        barThickness: screenCfg.bar.thickness, frameThickness: screenCfg.appearance.frameThickness,
        cardWidth: root.shellW, cardHeight: root.shellH, anchorX: Popouts.anchorX, anchorY: Popouts.anchorY,
        snap: screenTokens.radii.flare * 4
    })
    readonly property string edge: screenCfg.bar.edge
    readonly property real cutL: edge === "left" ? screenCfg.bar.thickness : screenCfg.appearance.frameThickness
    readonly property real cutR: root.width - (edge === "right" ? screenCfg.bar.thickness : screenCfg.appearance.frameThickness)
    readonly property real cutT: edge === "top" ? screenCfg.bar.thickness : screenCfg.appearance.frameThickness
    readonly property real cutB: root.height - (edge === "bottom" ? screenCfg.bar.thickness : screenCfg.appearance.frameThickness)
    // Animate growth from the bar/anchor while keeping the clamped side fixed
    // to its frame edge, so the popout stays connected for the whole animation.
    readonly property var animGeom: {
        const p = Math.max(0, root.presence);
        const g = root.placed;
        const w = Math.min(g.width * p, root.cutR - root.cutL);
        const h = Math.min(g.height * p, root.cutB - root.cutT);
        if (root.edge === "left" || root.edge === "right") {
            const x = root.edge === "left" ? g.x : g.x + g.width - w;
            let y;
            if (Math.abs(g.y - root.cutT) < 0.75)
                y = root.cutT;
            else if (Math.abs(g.y + g.height - root.cutB) < 0.75)
                y = root.cutB - h;
            else
                y = Popouts.anchorY - h / 2;
            y = Math.max(root.cutT, Math.min(y, root.cutB - h));
            return { x: x, y: y, width: w, height: h };
        }
        const y = root.edge === "top" ? g.y : g.y + g.height - h;
        let x;
        if (Math.abs(g.x - root.cutL) < 0.75)
            x = root.cutL;
        else if (Math.abs(g.x + g.width - root.cutR) < 0.75)
            x = root.cutR - w;
        else
            x = Popouts.anchorX - w / 2;
        x = Math.max(root.cutL, Math.min(x, root.cutR - w));
        return { x: x, y: y, width: w, height: h };
    }
    readonly property real shellX: root.animGeom.x
    readonly property real shellY: root.animGeom.y
    readonly property real shellWAnim: root.animGeom.width
    readonly property real shellHAnim: root.animGeom.height
    readonly property real maskX: root.activeHere ? (root.detached ? root.winfoRect.x : (root.cardW > 0 ? root.placed.x : 0)) : 0
    readonly property real maskY: root.activeHere ? (root.detached ? root.winfoRect.y : (root.cardW > 0 ? root.placed.y : 0)) : 0
    readonly property real maskWidth: root.activeHere ? (root.detached ? root.winfoRect.width : (root.cardW > 0 ? root.placed.width : 0)) : 0
    readonly property real maskHeight: root.activeHere ? (root.detached ? root.winfoRect.height : (root.cardW > 0 ? root.placed.height : 0)) : 0
    readonly property var currentComp: {
        switch (root.displayedName) {
        case "lockstatus": return lockstatusComp;
        case "audio": return audioComp;
        case "activewindow": return activewindowComp;
        case "network": return networkComp;
        case "wirelesspassword": return wirelesspasswordComp;
        case "bluetooth": return bluetoothComp;
        case "battery": return batteryComp;
        case "kblayout": return kblayoutComp;
        case "traymenu": return traymenuComp;
        default: return null;
        }
    }
    function syncDisplayed(): void {
        if (!root.activeHere || Popouts.detachedMode === "winfo" || Popouts.currentName === "")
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
    visible: root.activeHere || root.closing
    enabled: root.activeHere
    Behavior on presence {
        Anim {
            type: Anim.DefaultSpatial
        }
    }
    Timer {
        id: closingTimer
        interval: Math.max(1, Appearance.anim.defaultSpatial)
        repeat: false
        onTriggered: {
            if (!root.activeHere) {
                root.closing = false;
                root.closingDetached = false;
                root.detachedShown = false;
                root.displayedName = "";
            }
        }
    }
    onActiveHereChanged: {
        if (root.activeHere) {
            root.closing = false;
            root.closingDetached = false;
            closingTimer.stop();
            root.detachedShown = Popouts.detachedMode === "winfo";
            root.syncDisplayed();
            root.focusKeyboard();
        } else if (root.displayedName !== "" || root.detachedShown || root.closing) {
            root.closingDetached = root.detachedShown;
            root.closing = true;
            closingTimer.restart();
        }
    }
    Connections {
        target: Popouts
        function onCurrentNameChanged() {
            if (Popouts.currentName !== "") {
                root.syncDisplayed();
                root.focusKeyboard();
            }
        }
        function onDetachedModeChanged() {
            if (root.activeHere)
                root.detachedShown = Popouts.detachedMode === "winfo";
            root.syncDisplayed();
            root.focusKeyboard();
        }
        function onNeedsKeyboardChanged() {
            root.focusKeyboard();
        }
    }
    Item {
        id: popoutVisual
        anchors.fill: parent
        visible: root.showCard
        opacity: Math.min(1, root.presence)
        PopoutFrame {
            anchors.fill: parent
            shellX: root.shellX
            shellY: root.shellY
            shellWidth: root.shellWAnim
            shellHeight: root.shellHAnim
            presence: Math.min(1, root.presence)
        }
        Item {
            id: shell
            x: root.shellX
            y: root.shellY
            width: root.shellWAnim
            height: root.shellHAnim
            StyledRect {
                id: card
                x: root.edge === "right" ? shell.width - width - 12 : 12
                y: root.edge === "bottom" ? shell.height - height - 12 : 12
                width: Math.max(0, shell.width - 24)
                height: Math.max(0, shell.height - 24)
                radius: screenTokens.radii.cardLarge
                color: Colors.surface_container
            }
            Item {
                id: contentViewport
                x: card.x + 16
                y: card.y + 16
                width: Math.max(0, card.width - 32)
                height: Math.max(0, card.height - 32)
                clip: true
                Flickable {
                    id: contentFlick
                    anchors.fill: parent
                    contentWidth: width
                    contentHeight: root.contentHeight
                    flickableDirection: Flickable.VerticalFlick
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: contentHeight > height
                    clip: true
                    Loader {
                        id: contentLoader
                        active: root.activeHere || root.closing
                        width: root.contentWidth
                        height: root.contentHeight
                        sourceComponent: root.currentComp
                    }
                }
            }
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
        active: root.activeHere && Popouts.detachedMode === "winfo" || root.closing && root.closingDetached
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
    Component { id: lockstatusComp; LockStatusPopout {} }
    Component { id: audioComp; AudioPopout {} }
    Component { id: activewindowComp; ActiveWindowPopout {} }
    Component { id: networkComp; NetworkPopout {} }
    Component { id: wirelesspasswordComp; WirelessPasswordPopout {} }
    Component { id: bluetoothComp; BluetoothPopout {} }
    Component { id: batteryComp; BatteryPopout {} }
    Component { id: kblayoutComp; KbLayoutPopout {} }
    Component { id: traymenuComp; TrayMenuPopout {} }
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
