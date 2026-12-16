import QtQuick
import qs.components
import qs.config
import qs.services

// Single-line text setting. Emits `accepted(value)` on Enter or focus loss.
Item {
    id: root

    property string text: ""
    property string placeholder: ""

    signal accepted(string value)

    implicitWidth: 220
    implicitHeight: 40

    StyledRect {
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
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: root.placeholder
        color: Colors.outline
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.secondary
    }

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        verticalAlignment: TextInput.AlignVCenter
        color: Colors.on_surface
        selectionColor: Colors.primary
        selectedTextColor: Colors.on_primary
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.secondary
        clip: true
        activeFocusOnPress: true
        onEditingFinished: {
            if (text !== root.text)
                root.accepted(text);
        }
        Keys.onEscapePressed: event => {
            input.text = root.text;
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
