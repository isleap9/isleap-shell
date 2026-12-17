pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services
import "../../services/AssetPaths.js" as AssetPaths
import "../../services/DrawerRules.js" as DrawerRules

// Session actions shown in the bottom power drawer: Lock plus Caelestia's
// configurable hibernate/logout/reboot/shutdown commands. Destructive actions
// need a second click to confirm; keyboard and drag-down close are supported.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property bool active: false
    property int confirmIndex: -1
    property int focusedIndex: 0

    readonly property int rowHeight: 96
    readonly property string sessionGifPath: AssetPaths.resolvePath(screenCfg.paths.sessionGif, Quickshell.env("HOME"))
    readonly property string sessionGifUrl: root.sessionGifPath !== "" ? AssetPaths.assetUrl(screenCfg.paths.sessionGif, Quickshell.env("HOME")) : ""
    readonly property bool hasSessionGif: root.sessionGifUrl !== "" && sessionGifFile.exists
    readonly property var actions: [
        { id: "lock", icon: "lock", label: "Lock", confirm: false, lock: true, command: [] },
        { id: "hibernate", icon: screenCfg.session.icons.hibernate || "downloading", label: "Hibernate", confirm: true,
          command: screenCfg.session.commands.hibernate ?? ["hibernate"] },
        { id: "logout", icon: screenCfg.session.icons.logout || "logout", label: "Log out", confirm: true,
          command: screenCfg.session.commands.logout ?? ["logout"] },
        { id: "reboot", icon: screenCfg.session.icons.reboot || "cached", label: "Reboot", confirm: true,
          command: screenCfg.session.commands.reboot ?? ["reboot"] },
        { id: "shutdown", icon: screenCfg.session.icons.shutdown || "power_settings_new", label: "Shut down", confirm: true,
          command: screenCfg.session.commands.shutdown ?? ["poweroff"] }
    ]

    implicitWidth: 616 + (root.hasSessionGif ? 78 : 0)
    implicitHeight: root.rowHeight
    focus: root.active

    onActiveChanged: {
        if (active) {
            confirmIndex = -1;
            focusedIndex = 0;
            Qt.callLater(() => {
                if (root.active)
                    root.forceActiveFocus();
            });
        } else {
            confirmIndex = -1;
            confirmTimer.stop();
        }
    }

    FileView {
        id: sessionGifFile
        path: root.active ? root.sessionGifPath : ""
        blockLoading: false
        printErrors: false
        property bool exists: false
        onPathChanged: exists = false
        onLoaded: exists = true
        onLoadFailed: exists = false
    }

    function moveFocus(delta: int): void {
        const count = root.actions.length;
        if (count <= 0)
            return;
        root.focusedIndex = (root.focusedIndex + delta + count) % count;
    }

    function trigger(index: int): void {
        const action = root.actions[index];
        if (!action)
            return;
        if (action.confirm && root.confirmIndex !== index) {
            root.confirmIndex = index;
            confirmTimer.restart();
            return;
        }
        confirmTimer.stop();
        root.confirmIndex = -1;
        Drawers.close();
        if (action.lock) {
            SessionManager.lock();
            return;
        }
        const cmd = DrawerRules.commandList(action.command);
        if (cmd.length > 0 && !SessionManager.exec(cmd))
            Quickshell.execDetached(cmd);
    }

    Keys.onLeftPressed: event => {
        root.moveFocus(-1);
        event.accepted = true;
    }
    Keys.onRightPressed: event => {
        root.moveFocus(1);
        event.accepted = true;
    }
    Keys.onReturnPressed: event => {
        root.trigger(root.focusedIndex);
        event.accepted = true;
    }
    Keys.onEnterPressed: event => {
        root.trigger(root.focusedIndex);
        event.accepted = true;
    }
    Keys.onEscapePressed: event => {
        Drawers.close();
        event.accepted = true;
    }
    Keys.onTabPressed: event => {
        root.moveFocus((event.modifiers & Qt.ShiftModifier) !== 0 ? -1 : 1);
        event.accepted = true;
    }
    Keys.onBacktabPressed: event => {
        root.moveFocus(-1);
        event.accepted = true;
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space) {
            root.trigger(root.focusedIndex);
            event.accepted = true;
            return;
        }
        if (!screenCfg.session.vimKeybinds || (event.modifiers & Qt.ControlModifier) === 0)
            return;
        if (event.key === Qt.Key_J || event.key === Qt.Key_N) {
            root.moveFocus(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_K || event.key === Qt.Key_P) {
            root.moveFocus(-1);
            event.accepted = true;
        }
    }

    Timer {
        id: confirmTimer
        interval: 3500
        repeat: false
        onTriggered: root.confirmIndex = -1
    }

    DragHandler {
        id: closeDrag
        target: null
        xAxis.enabled: false
        property real lastY: 0
        property bool wasActive: false

        onActiveChanged: {
            if (active) {
                wasActive = true;
                lastY = 0;
            } else if (wasActive) {
                wasActive = false;
                if (DrawerRules.sessionCloseDrag(lastY, Math.max(1, screenCfg.session.dragThreshold || 30)))
                    Drawers.close();
            }
        }
        onTranslationChanged: {
            if (active)
                lastY = translation.y;
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 10

        Repeater {
            model: root.actions.slice(0, 3)

            delegate: PowerActionCard {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                Layout.fillHeight: true
                action: modelData
                actionIndex: index
                focused: root.active && root.focusedIndex === index
                confirming: root.confirmIndex === index
                onActivated: function(i) { root.trigger(i); }
                onHovered: function(i) { root.focusedIndex = i; }
            }
        }

        Item {
            visible: root.hasSessionGif
            Layout.preferredWidth: root.hasSessionGif ? 68 : 0
            Layout.preferredHeight: 68
            Layout.alignment: Qt.AlignVCenter

            AnimatedImage {
                anchors.fill: parent
                visible: root.hasSessionGif
                source: root.hasSessionGif ? root.sessionGifUrl : ""
                playing: root.active
                speed: screenCfg.general.sessionGifSpeed
                asynchronous: true
                fillMode: Image.PreserveAspectFit
            }
        }

        Repeater {
            model: root.actions.slice(3)

            delegate: PowerActionCard {
                required property var modelData
                required property int index
                readonly property int globalIndex: index + 3
                Layout.fillWidth: true
                Layout.fillHeight: true
                action: modelData
                actionIndex: globalIndex
                focused: root.active && root.focusedIndex === globalIndex
                confirming: root.confirmIndex === globalIndex
                onActivated: function(i) { root.trigger(i); }
                onHovered: function(i) { root.focusedIndex = i; }
            }
        }
    }
}
