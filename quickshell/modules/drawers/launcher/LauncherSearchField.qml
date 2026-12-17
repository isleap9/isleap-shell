pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Search pill for the launcher. Owns the text input and keyboard handling;
// the parent launcher maps the emitted signals to navigation/mode actions.
StyledRect {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    property alias text: input.text
    property string placeholder: ""
    property bool wallpaperMode: false

    signal accepted
    signal escapePressed
    signal move(int dx, int dy)
    signal tabPressed(bool shift)
    signal textEdited()

    radius: height / 2
    color: Colors.surface_container_high

    function focusInput(): void {
        input.forceActiveFocus();
    }

    function setText(value: string): void {
        input.text = value;
    }

    function clear(): void {
        input.text = "";
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.focusInput()
    }

    MaterialIcon {
        x: 20
        anchors.verticalCenter: parent.verticalCenter
        icon: "search"
        size: 24
        color: Colors.on_surface_variant
    }

    Text {
        x: 56
        anchors.verticalCenter: parent.verticalCenter
        visible: opacity > 0.001
        opacity: input.text.length === 0 ? 1 : 0
        text: root.placeholder
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: 16

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    TextInput {
        id: input
        x: 56
        width: parent.width - 56 - 48
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        selectByMouse: true
        color: Colors.on_surface
        selectionColor: Colors.primary
        selectedTextColor: Colors.on_primary
        font.family: screenTokens.fonts.ui
        font.pixelSize: 16

        onTextChanged: root.textEdited()

        onActiveFocusChanged: {
            if (!activeFocus)
                Wallpapers.requestPalette("");
        }

        Keys.onPressed: event => {
            if (!screenCfg.launcher.vimKeybinds)
                return;
            if ((event.modifiers & Qt.ControlModifier) === 0)
                return;
            if (event.key === Qt.Key_J || event.key === Qt.Key_N) {
                root.move(0, 1);
                event.accepted = true;
            } else if (event.key === Qt.Key_K || event.key === Qt.Key_P) {
                root.move(0, -1);
                event.accepted = true;
            }
        }

        Keys.onUpPressed: event => {
            root.move(0, -1);
            event.accepted = true;
        }
        Keys.onDownPressed: event => {
            root.move(0, 1);
            event.accepted = true;
        }
        Keys.onLeftPressed: event => {
            if (root.wallpaperMode) {
                root.move(-1, 0);
                event.accepted = true;
            }
        }
        Keys.onRightPressed: event => {
            if (root.wallpaperMode) {
                root.move(1, 0);
                event.accepted = true;
            }
        }
        Keys.onReturnPressed: event => {
            root.accepted();
            event.accepted = true;
        }
        Keys.onEnterPressed: event => {
            root.accepted();
            event.accepted = true;
        }
        Keys.onEscapePressed: event => {
            root.escapePressed();
            event.accepted = true;
        }
        Keys.onTabPressed: event => {
            root.tabPressed((event.modifiers & Qt.ShiftModifier) !== 0);
            event.accepted = true;
        }
        Keys.onBacktabPressed: event => {
            root.tabPressed(true);
            event.accepted = true;
        }
    }

    Item {
        id: clearButton
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        visible: opacity > 0.001
        opacity: input.text.length > 0 ? 1 : 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        MaterialIcon {
            anchors.centerIn: parent
            icon: "clear"
            size: 20
            color: Colors.on_surface_variant
        }

        DashState {
            anchors.fill: parent
            radius: 18
            color: Colors.on_surface_variant
            enabled: input.text.length > 0
            onClicked: {
                input.text = "";
                input.forceActiveFocus();
            }
        }
    }
}
