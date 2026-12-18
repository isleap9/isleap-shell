import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Compact editable text field used for prefix characters and keybind combos.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property string text: ""
    property string placeholderText: ""
    property int maximumLength: 32767

    signal edited(string value)
    signal accepted
    signal editingFinished()

    implicitWidth: 120
    implicitHeight: 40

    StyledRect {
        id: background
        anchors.fill: parent
        radius: 12
        color: Colors.surface_container_highest
        border.width: input.activeFocus ? 2 : 1
        border.color: input.activeFocus ? Colors.primary : Colors.outline_variant

        Behavior on border.color {
            CAnim {}
        }

        MouseArea {
            anchors.fill: parent
            onClicked: input.forceActiveFocus()
        }
    }

    Text {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: root.placeholderText
        color: Colors.outline
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
        elide: Text.ElideRight
    }

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        verticalAlignment: TextInput.AlignVCenter
        color: Colors.on_surface
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
        font.weight: screenTokens.fonts.weightMedium
        selectionColor: Colors.primary
        selectedTextColor: Colors.on_primary
        clip: true
        activeFocusOnPress: true
        maximumLength: root.maximumLength

        onTextEdited: root.edited(text)
        onActiveFocusChanged: {
            if (!activeFocus)
                root.editingFinished();
        }
        Keys.onReturnPressed: event => {
            root.accepted();
            input.focus = false;
            event.accepted = true;
        }
        Keys.onEnterPressed: event => {
            root.accepted();
            input.focus = false;
            event.accepted = true;
        }
    }

    Binding {
        target: input
        property: "text"
        value: root.text
        when: !input.activeFocus
        restoreMode: Binding.RestoreNone
    }
}
