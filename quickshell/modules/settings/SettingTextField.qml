import QtQuick
import qs.components
import qs.config
import qs.services

// Compact editable text field used for prefix characters and keybind combos.
Item {
    id: root

    property string text: ""
    property string placeholderText: ""
    property int maximumLength: 32767

    signal edited(string value)
    signal accepted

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
            ColorAnimation {
                duration: Appearance.anim.hover
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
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
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.secondary
        elide: Text.ElideRight
    }

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        verticalAlignment: TextInput.AlignVCenter
        color: Colors.on_surface
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.secondary
        font.weight: Appearance.fonts.weightMedium
        selectionColor: Colors.primary
        selectedTextColor: Colors.on_primary
        clip: true
        activeFocusOnPress: true
        maximumLength: root.maximumLength

        onTextEdited: root.edited(text)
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
