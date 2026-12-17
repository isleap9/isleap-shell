import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Modal card for rename / new folder (with text input), permanent delete
// confirmation, and inline error feedback. `dialog` is a plain object:
//   { title, message, input, value, placeholder, confirmLabel, cancelLabel,
//     danger, error }
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var dialog: null

    signal confirmed(string value)
    signal cancelled

    readonly property string cancelText: root.dialog ? (root.dialog.cancelLabel ?? "Cancel") : "Cancel"

    anchors.fill: parent
    visible: root.dialog !== null
    z: 4000

    onDialogChanged: {
        if (!root.dialog)
            return;
        Qt.callLater(() => {
            if (!root.dialog)
                return;
            if (root.dialog.input === true) {
                input.text = root.dialog.value ?? "";
                input.forceActiveFocus();
                input.selectAll();
            } else {
                root.forceActiveFocus();
            }
        });
    }

    function confirm(): void {
        root.confirmed(input.visible ? input.text : "");
    }

    Keys.onEscapePressed: event => {
        root.cancelled();
        event.accepted = true;
    }
    Keys.onReturnPressed: event => {
        if (!input.visible)
            root.confirm();
        event.accepted = true;
    }
    Keys.onEnterPressed: event => {
        if (!input.visible)
            root.confirm();
        event.accepted = true;
    }

    Rectangle {
        anchors.fill: parent
        color: Colors.scrim
        opacity: 0.55
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: root.cancelled()
    }

    StyledRect {
        id: card

        width: Math.min(432, root.width - 48)
        height: cardContent.implicitHeight + 48
        anchors.centerIn: parent
        radius: 24
        color: Colors.surface_container_high
        border.width: 1
        border.color: Colors.outline_variant

        // Swallow clicks so they do not reach the scrim behind the card.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        ColumnLayout {
            id: cardContent

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 24
            spacing: 12

            Text {
                Layout.fillWidth: true
                text: root.dialog ? (root.dialog.title ?? "") : ""
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: 18
                font.weight: Font.Medium
                wrapMode: Text.Wrap
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.dialog ? (root.dialog.message ?? "") : ""
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.secondary
                wrapMode: Text.Wrap
            }

            StyledRect {
                Layout.fillWidth: true
                visible: root.dialog && root.dialog.input === true
                implicitHeight: 48
                radius: 16
                color: Colors.surface_container_highest
                border.width: input.activeFocus ? 1 : 0
                border.color: Colors.primary

                TextInput {
                    id: input

                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    selectByMouse: true
                    color: Colors.on_surface
                    selectionColor: Colors.primary
                    selectedTextColor: Colors.on_primary
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.body

                    onAccepted: root.confirm()
                }
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.dialog ? (root.dialog.error ?? "") : ""
                color: Colors.error
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                wrapMode: Text.Wrap
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8

                Item { Layout.fillWidth: true }

                // Cancel (tonal). Hidden when cancelLabel is empty (info dialogs).
                Item {
                    visible: root.cancelText.length > 0
                    implicitWidth: cancelLabel.implicitWidth + 32
                    implicitHeight: 40
                    opacity: cancelMouse.containsMouse ? 1 : 0.92

                    StyledRect {
                        anchors.fill: parent
                        radius: 20
                        color: Colors.surface_container_highest
                    }

                    Text {
                        id: cancelLabel
                        anchors.centerIn: parent
                        text: root.cancelText
                        color: Colors.on_surface
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.secondary
                        font.weight: Font.Medium
                    }

                    StateLayer {
                        radius: 20
                        hovered: cancelMouse.containsMouse
                        pressed: cancelMouse.pressed
                    }

                    MouseArea {
                        id: cancelMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.cancelled()
                    }
                }

                // Confirm (filled or error for destructive actions)
                Item {
                    id: confirmButton

                    readonly property bool danger: root.dialog ? root.dialog.danger === true : false

                    implicitWidth: confirmLabel.implicitWidth + 36
                    implicitHeight: 40

                    StyledRect {
                        anchors.fill: parent
                        radius: 20
                        color: confirmButton.danger ? Colors.error : Colors.primary
                        scale: confirmMouse.pressed ? 0.97 : 1.0

                        Behavior on scale {
                            Anim {
                                type: Anim.FastSpatial
                            }
                        }
                    }

                    Text {
                        id: confirmLabel
                        anchors.centerIn: parent
                        text: root.dialog ? (root.dialog.confirmLabel ?? "OK") : "OK"
                        color: confirmButton.danger ? Colors.on_error : Colors.on_primary
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.secondary
                        font.weight: Font.Medium
                    }

                    StateLayer {
                        radius: 20
                        hovered: confirmMouse.containsMouse
                        pressed: confirmMouse.pressed
                        tint: confirmButton.danger ? Colors.on_error : Colors.on_primary
                    }

                    MouseArea {
                        id: confirmMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.confirm()
                    }
                }
            }
        }
    }
}
