import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.services

// Full-screen region picker used by `isleap screenshot --region`.
// `open` selects over the live screen; `openFreeze` first grabs a frozen
// screenshot with grim and selects over that image.
PanelWindow {
    id: root

    visible: false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "isleap-picker"
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    screen: {
        const name = Hyprland.focusedMonitor?.name;
        return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
    }

    readonly property string homeDir: Quickshell.env("HOME") || ""
    readonly property string stateDir: Quickshell.env("XDG_STATE_HOME") || (root.homeDir + "/.local/state")
    readonly property string freezePath: root.stateDir + "/isleap-shell/picker-freeze.png"
    readonly property string cliPath: root.homeDir + "/Documents/GitHub/isleap-shell/scripts/isleap"

    property string frozenSource: ""
    property bool dragging: false
    property real startX: 0
    property real startY: 0
    property real curX: 0
    property real curY: 0

    readonly property real selX: Math.min(root.startX, root.curX)
    readonly property real selY: Math.min(root.startY, root.curY)
    readonly property real selW: Math.abs(root.curX - root.startX)
    readonly property real selH: Math.abs(root.curY - root.startY)

    function begin(freeze: bool): void {
        root.startX = 0;
        root.startY = 0;
        root.curX = 0;
        root.curY = 0;
        root.dragging = false;
        root.frozenSource = "";
        if (freeze) {
            const monitor = Hyprland.focusedMonitor?.name ?? "";
            grimProc.command = monitor.length > 0
                ? ["grim", "-o", monitor, root.freezePath]
                : ["grim", root.freezePath];
            grimProc.running = true;
        } else {
            root.visible = true;
            Qt.callLater(() => focusItem.forceActiveFocus());
        }
    }

    function cancel(): void {
        if (grimProc.running)
            grimProc.running = false;
        root.dragging = false;
        root.visible = false;
        root.frozenSource = "";
    }

    function finish(): void {
        const w = Math.round(root.selW);
        const h = Math.round(root.selH);
        if (w < 4 || h < 4) {
            root.cancel();
            return;
        }
        const monitor = Hyprland.focusedMonitor;
        const ox = Math.round(Number(monitor?.x ?? 0));
        const oy = Math.round(Number(monitor?.y ?? 0));
        const geometry = `${Math.round(root.selX) + ox},${Math.round(root.selY) + oy} ${w}x${h}`;
        root.dragging = false;
        root.visible = false;
        root.frozenSource = "";
        captureProc.command = [root.cliPath, "screenshot", "--region", geometry];
        captureProc.running = true;
    }

    Process {
        id: grimProc

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.cancel();
                return;
            }
            root.frozenSource = "file://" + root.freezePath + "?t=" + Date.now();
            root.visible = true;
            Qt.callLater(() => focusItem.forceActiveFocus());
        }
    }

    Process {
        id: captureProc
    }

    IpcHandler {
        target: "picker"

        function open(): void {
            root.begin(false);
        }

        function openFreeze(): void {
            root.begin(true);
        }

        function close(): void {
            root.cancel();
        }
    }

    Image {
        anchors.fill: parent
        visible: root.frozenSource.length > 0
        source: root.frozenSource
        fillMode: Image.Stretch
        cache: false
    }

    // Dim everything, then brighten the selected area with four cutout rects.
    Rectangle {
        anchors.fill: parent
        visible: !root.dragging
        color: "black"
        opacity: 0.35
    }

    Rectangle {
        visible: root.dragging
        x: 0
        y: 0
        width: root.width
        height: root.selY
        color: "black"
        opacity: 0.35
    }

    Rectangle {
        visible: root.dragging
        x: 0
        y: root.selY + root.selH
        width: root.width
        height: Math.max(0, root.height - (root.selY + root.selH))
        color: "black"
        opacity: 0.35
    }

    Rectangle {
        visible: root.dragging
        x: 0
        y: root.selY
        width: root.selX
        height: root.selH
        color: "black"
        opacity: 0.35
    }

    Rectangle {
        visible: root.dragging
        x: root.selX + root.selW
        y: root.selY
        width: Math.max(0, root.width - (root.selX + root.selW))
        height: root.selH
        color: "black"
        opacity: 0.35
    }

    Rectangle {
        visible: root.dragging
        x: root.selX
        y: root.selY
        width: root.selW
        height: root.selH
        color: "transparent"
        border.width: 2
        border.color: Colors.primary
    }

    Item {
        id: focusItem
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: root.cancel()
        Keys.onReturnPressed: root.finish()
        Keys.onEnterPressed: root.finish()
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.CrossCursor
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) {
                root.cancel();
                return;
            }
            root.dragging = true;
            root.startX = mouse.x;
            root.startY = mouse.y;
            root.curX = mouse.x;
            root.curY = mouse.y;
        }
        onPositionChanged: mouse => {
            if (!root.dragging)
                return;
            root.curX = Math.max(0, Math.min(root.width, mouse.x));
            root.curY = Math.max(0, Math.min(root.height, mouse.y));
        }
        onReleased: mouse => {
            if (mouse.button !== Qt.LeftButton || !root.dragging)
                return;
            root.curX = Math.max(0, Math.min(root.width, mouse.x));
            root.curY = Math.max(0, Math.min(root.height, mouse.y));
            root.finish();
        }
    }
}
