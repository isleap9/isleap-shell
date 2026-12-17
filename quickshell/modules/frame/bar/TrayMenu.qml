pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services
import qs.modules.drawers

// Tray context menu drawn as a partial drawer attached to the bar edge:
// surface-colored background merged into the frame, rounded free corners and
// concave flares at the two junctions, with the menu card on surface_container.
PanelWindow {
    id: root

    property var shellScreen: null
    property string edge: "top"
    property var item: null
    property rect anchorRect: Qt.rect(0, 0, 0, 0)
    property var stack: []
    property bool done: false
    property bool closing: false
    property bool grabArmed: false
    property bool switchRunning: false
    property real progress: 0
    property var pendingStack: null

    signal dismissed

    readonly property string barEdge: root.edge || Config.bar.edge || "top"
    readonly property real screenWidth: root.shellScreen ? root.shellScreen.width : 1920
    readonly property real screenHeight: root.shellScreen ? root.shellScreen.height : 1080
    readonly property int frameThickness: Config.appearance.frameThickness
    readonly property int barThickness: Config.bar.thickness
    readonly property int edgeLeft: root.barEdge === "left" ? root.barThickness : root.frameThickness
    readonly property int edgeRight: root.barEdge === "right" ? root.barThickness : root.frameThickness
    readonly property int edgeTop: root.barEdge === "top" ? root.barThickness : root.frameThickness
    readonly property int edgeBottom: root.barEdge === "bottom" ? root.barThickness : root.frameThickness
    readonly property real cutoutX: root.edgeLeft
    readonly property real cutoutY: root.edgeTop
    readonly property real cutoutRight: root.screenWidth - root.edgeRight
    readonly property real cutoutBottom: root.screenHeight - root.edgeBottom

    readonly property int menuMargin: 12
    readonly property int menuWidth: 268
    property real menuCardHeight: Math.min(rows.implicitHeight + 16, Math.max(100, root.screenHeight - 180))

    Behavior on menuCardHeight {
        Anim {
            type: Anim.DefaultSpatial
        }
    }
    readonly property real fullWidth: root.menuWidth + root.menuMargin * 2
    readonly property real fullHeight: root.menuCardHeight + root.menuMargin * 2
    readonly property real anchorCenterX: root.anchorRect.x + root.anchorRect.width / 2
    readonly property real anchorCenterY: root.anchorRect.y + root.anchorRect.height / 2

    readonly property real fullX: {
        if (root.barEdge === "left")
            return root.cutoutX;
        if (root.barEdge === "right")
            return root.cutoutRight - root.fullWidth;
        const minX = root.cutoutX + 12;
        const maxX = root.cutoutRight - root.fullWidth - 12;
        if (maxX <= minX)
            return root.cutoutX;
        return Math.max(minX, Math.min(maxX, root.anchorCenterX - root.fullWidth / 2));
    }
    readonly property real fullY: {
        if (root.barEdge === "top")
            return root.cutoutY;
        if (root.barEdge === "bottom")
            return root.cutoutBottom - root.fullHeight;
        const minY = root.cutoutY + 12;
        const maxY = root.cutoutBottom - root.fullHeight - 12;
        if (maxY <= minY)
            return root.cutoutY;
        return Math.max(minY, Math.min(maxY, root.anchorCenterY - root.fullHeight / 2));
    }

    readonly property real areaX: root.barEdge === "right"
        ? root.cutoutRight - root.fullWidth * root.progress
        : root.fullX
    readonly property real areaY: root.barEdge === "bottom"
        ? root.cutoutBottom - root.fullHeight * root.progress
        : root.fullY
    readonly property real areaWidth: (root.barEdge === "left" || root.barEdge === "right")
        ? root.fullWidth * root.progress
        : root.fullWidth
    readonly property real areaHeight: (root.barEdge === "top" || root.barEdge === "bottom")
        ? root.fullHeight * root.progress
        : root.fullHeight

    readonly property var currentMenu: root.stack.length > 0
        ? root.stack[root.stack.length - 1]
        : root.item
            ? root.item.menu
            : null

    screen: root.shellScreen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "isleap-tray-menu"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    mask: Region {
        x: Math.round(root.areaX)
        y: Math.round(root.areaY)
        width: Math.round(root.areaWidth)
        height: Math.round(root.areaHeight)
    }

    function switchMenu(newStack): void {
        if (root.closing)
            return;
        if (root.switchRunning) {
            root.pendingStack = newStack;
            return;
        }
        root.pendingStack = newStack;
        root.switchRunning = true;
        menuSwitchAnim.restart();
    }

    function close(): void {
        if (root.closing || root.done)
            return;
        root.closing = true;
        root.grabArmed = false;
        openAnim.stop();
        menuSwitchAnim.stop();
        root.switchRunning = false;
        closeAnim.from = root.progress;
        closeAnim.restart();
    }

    function finishClose(): void {
        if (root.done)
            return;
        root.done = true;
        root.dismissed();
    }

    function backgroundPath(): string {
        if (root.areaWidth < 0.01 || root.areaHeight < 0.01)
            return "";
        const horizontal = root.barEdge === "top" || root.barEdge === "bottom";
        const rr = Math.max(0, Math.min(
            Appearance.radii.drawer,
            horizontal ? root.areaHeight : root.areaWidth,
            horizontal ? root.fullWidth / 2 : root.fullHeight / 2
        )).toFixed(2);
        const r = Number(rr);
        const P = v => Number(v).toFixed(2);

        // The shape stays inside the cutout so it never paints over the bar
        // strip (and the tray icons); the frame behind it is the same surface
        // color, so the junction is seamless.
        switch (root.barEdge) {
        case "top": {
            const left = root.fullX;
            const right = root.fullX + root.fullWidth;
            const top = root.cutoutY;
            const bottom = root.cutoutY + root.areaHeight;
            return `M ${P(left)} ${P(top)} L ${P(right)} ${P(top)} L ${P(right)} ${P(bottom - r)} A ${rr} ${rr} 0 0 1 ${P(right - r)} ${P(bottom)} L ${P(left + r)} ${P(bottom)} A ${rr} ${rr} 0 0 1 ${P(left)} ${P(bottom - r)} Z`;
        }
        case "bottom": {
            const left = root.fullX;
            const right = root.fullX + root.fullWidth;
            const top = root.cutoutBottom - root.areaHeight;
            const bottom = root.cutoutBottom;
            return `M ${P(left + r)} ${P(top)} L ${P(right - r)} ${P(top)} A ${rr} ${rr} 0 0 1 ${P(right)} ${P(top + r)} L ${P(right)} ${P(bottom)} L ${P(left)} ${P(bottom)} L ${P(left)} ${P(top + r)} A ${rr} ${rr} 0 0 1 ${P(left + r)} ${P(top)} Z`;
        }
        case "left": {
            const left = root.cutoutX;
            const right = root.cutoutX + root.areaWidth;
            const top = root.fullY;
            const bottom = root.fullY + root.fullHeight;
            return `M ${P(left)} ${P(top)} L ${P(right - r)} ${P(top)} A ${rr} ${rr} 0 0 1 ${P(right)} ${P(top + r)} L ${P(right)} ${P(bottom - r)} A ${rr} ${rr} 0 0 1 ${P(right - r)} ${P(bottom)} L ${P(left)} ${P(bottom)} Z`;
        }
        default: {
            const left = root.cutoutRight - root.areaWidth;
            const right = root.cutoutRight;
            const top = root.fullY;
            const bottom = root.fullY + root.fullHeight;
            return `M ${P(left + r)} ${P(top)} L ${P(right)} ${P(top)} L ${P(right)} ${P(bottom)} L ${P(left + r)} ${P(bottom)} A ${rr} ${rr} 0 0 1 ${P(left)} ${P(bottom - r)} L ${P(left)} ${P(top + r)} A ${rr} ${rr} 0 0 1 ${P(left + r)} ${P(top)} Z`;
        }
        }
    }

    Anim {
        id: openAnim
        target: root
        property: "progress"
        from: 0
        to: 1
        type: Anim.DefaultSpatial
    }

    Anim {
        id: closeAnim
        target: root
        property: "progress"
        to: 0
        type: Anim.DefaultSpatial
        onFinished: root.finishClose()
    }

    SequentialAnimation {
        id: menuSwitchAnim
        running: false

        ParallelAnimation {
            Anim {
                target: rows
                property: "opacity"
                to: 0
                type: Anim.FastEffects
            }
            Anim {
                target: rows
                property: "scale"
                to: 0.9
                type: Anim.FastEffects
            }
        }
        ScriptAction {
            script: {
                if (root.pendingStack !== null) {
                    root.stack = root.pendingStack;
                    root.pendingStack = null;
                }
                rows.opacity = 0;
                rows.scale = 0.92;
            }
        }
        ParallelAnimation {
            Anim {
                target: rows
                property: "opacity"
                to: 1
                type: Anim.DefaultEffects
            }
            Anim {
                target: rows
                property: "scale"
                to: 1
                type: Anim.DefaultSpatial
            }
        }
        ScriptAction {
            script: {
                root.switchRunning = false;
                if (root.pendingStack !== null) {
                    const next = root.pendingStack;
                    root.pendingStack = null;
                    root.switchMenu(next);
                }
            }
        }
    }

    Timer {
        interval: 40
        running: true
        onTriggered: {
            if (!root.closing && !root.done)
                root.grabArmed = true;
        }
    }

    Component.onCompleted: openAnim.start()

    QsMenuOpener {
        id: opener
        menu: root.currentMenu
    }

    HyprlandFocusGrab {
        active: root.grabArmed && !root.closing
        windows: [root]
        onCleared: {
            if (root.grabArmed && !root.closing)
                root.close();
        }
    }

    Item {
        id: keyFocus
        anchors.fill: parent
        focus: true
        enabled: !root.closing && !root.done
        Component.onCompleted: keyFocus.forceActiveFocus()
        Keys.onEscapePressed: event => {
            root.close();
            event.accepted = true;
        }
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Backspace && root.stack.length > 0) {
                root.stack = root.stack.slice(0, -1);
                event.accepted = true;
            }
        }
    }

    // Surface-colored drawer background merged into the frame.
    Shape {
        anchors.fill: parent
        visible: root.areaWidth > 0.01 && root.areaHeight > 0.01

        ShapePath {
            fillColor: Colors.surface
            strokeColor: "transparent"
            strokeWidth: 0
            PathSvg { path: root.backgroundPath() }

            Behavior on fillColor {
                CAnim {}
            }
        }
    }

    // Flares joining the drawer to the bar frame.
    Flare {
        visible: root.progress > 0.001
        fillCorner: root.barEdge === "right" ? "bottomRight"
            : root.barEdge === "left" ? "bottomLeft"
            : root.barEdge === "top" ? "topRight" : "bottomRight"
        x: root.barEdge === "right" ? root.cutoutRight - radius + 1
            : root.barEdge === "left" ? root.cutoutX - 1
            : root.fullX - radius + 1
        y: root.barEdge === "top" ? root.cutoutY - 1
            : root.barEdge === "bottom" ? root.cutoutBottom - radius + 1
            : root.fullY - radius + 1
        scale: root.progress
    }

    Flare {
        visible: root.progress > 0.001
        fillCorner: root.barEdge === "right" ? "topRight"
            : root.barEdge === "left" ? "topLeft"
            : root.barEdge === "top" ? "topLeft" : "bottomLeft"
        x: root.barEdge === "right" ? root.cutoutRight - radius + 1
            : root.barEdge === "left" ? root.cutoutX - 1
            : root.fullX + root.fullWidth - 1
        y: root.barEdge === "top" ? root.cutoutY - 1
            : root.barEdge === "bottom" ? root.cutoutBottom - radius + 1
            : root.fullY + root.fullHeight - 1
        scale: root.progress
    }

    Item {
        id: contentClip
        visible: root.areaWidth > 0.01 && root.areaHeight > 0.01
        enabled: !root.closing && !root.done
        opacity: Math.min(1, Math.max(0, root.progress))
        x: root.areaX
        y: root.areaY
        width: root.areaWidth
        height: root.areaHeight
        clip: true

        StyledRect {
            id: card

            width: root.menuWidth
            height: root.menuCardHeight
            x: root.barEdge === "right" ? contentClip.width - width - root.menuMargin : root.menuMargin
            y: root.barEdge === "bottom" ? contentClip.height - height - root.menuMargin : root.menuMargin
            radius: Appearance.radii.card
            color: Colors.surface_container
            clip: true

            Flickable {
                id: flick
                anchors.fill: parent
                anchors.margins: 8
                contentWidth: width
                contentHeight: rows.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height

                Column {
                    id: rows
                    width: flick.width
                    spacing: 2
                    transformOrigin: Item.Center
                    opacity: 1
                    scale: 1

                    TrayMenuRow {
                        visible: root.stack.length > 0
                        width: rows.width
                        label: "Back"
                        iconText: "arrow_back"
                        onActivated: root.switchMenu(root.stack.slice(0, -1))
                    }

                    Repeater {
                        model: opener.children

                        delegate: TrayMenuRow {
                            id: menuRow

                            required property var modelData
                            readonly property var entry: menuRow.modelData

                            width: rows.width
                            separator: menuRow.entry ? menuRow.entry.isSeparator === true : false
                            enabled: menuRow.entry ? menuRow.entry.enabled !== false : true
                            label: menuRow.entry && !menuRow.entry.isSeparator
                                ? String(menuRow.entry.text || "").replace(/_(?!_)/g, "")
                                : ""
                            iconSource: menuRow.entry && !menuRow.entry.isSeparator && menuRow.entry.icon
                                ? menuRow.entry.icon
                                : ""
                            checkType: menuRow.entry && !menuRow.entry.isSeparator
                                ? menuRow.entry.buttonType
                                : QsMenuButtonType.None
                            checked: menuRow.entry ? menuRow.entry.checkState === Qt.Checked : false
                            hasChildren: menuRow.entry && !menuRow.entry.isSeparator
                                ? menuRow.entry.hasChildren === true
                                : false

                            onActivated: {
                                const entry = menuRow.entry;
                                if (!entry || entry.isSeparator || !entry.enabled)
                                    return;
                                if (entry.hasChildren) {
                                    root.switchMenu(root.stack.concat([entry]));
                                } else {
                                    entry.triggered();
                                    root.close();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
