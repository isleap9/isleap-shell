import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Pill search field. Typing filters the current folder recursively; arrow and
// Enter keys are forwarded to the window so results can be picked directly.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property string query: ""
    property string placeholder: "Search"
    property bool searching: false

    signal edited(string text)
    signal searchUp
    signal searchDown
    signal searchActivate
    signal searchEscape

    implicitWidth: 220
    implicitHeight: 40

    function focusSearch(selectAll): void {
        input.forceActiveFocus();
        if (selectAll !== false)
            input.selectAll();
        else
            input.cursorPosition = input.text.length;
    }

    StyledRect {
        anchors.fill: parent
        radius: height / 2
        color: Colors.surface_container_high
        border.width: input.activeFocus ? 1 : 0
        border.color: Colors.primary

        Behavior on color {
            CAnim {}
        }
    }

    MaterialIcon {
        id: icon
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        icon: "search"
        size: 20
        color: input.activeFocus ? Colors.primary : Colors.on_surface_variant
    }

    Text {
        x: 38
        width: parent.width - 38 - 12
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: root.placeholder
        elide: Text.ElideRight
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
    }

    TextInput {
        id: input

        x: 38
        width: parent.width - 38 - (root.query.length > 0 ? 36 : 12)
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        selectByMouse: true
        text: root.query
        color: Colors.on_surface
        selectionColor: Colors.primary
        selectedTextColor: Colors.on_primary
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary

        onTextEdited: root.edited(text)

        Keys.onUpPressed: event => {
            root.searchUp();
            event.accepted = true;
        }
        Keys.onDownPressed: event => {
            root.searchDown();
            event.accepted = true;
        }
        Keys.onReturnPressed: event => {
            root.searchActivate();
            event.accepted = true;
        }
        Keys.onEnterPressed: event => {
            root.searchActivate();
            event.accepted = true;
        }
        Keys.onEscapePressed: event => {
            root.searchEscape();
            event.accepted = true;
        }
    }

    FmIconButton {
        visible: root.query.length > 0
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        diameter: 32
        iconSize: 18
        icon: "close"
        tooltip: "Clear search (Esc)"
        onClicked: root.edited("")
    }
}
