import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Keybind settings: edit shell action keys, add custom bindings and show the
// generated Lua file. The generated file is separate; main Hyprland configs
// are never modified.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function resetPage(): void {
        Keybinds.resetPage();
    }

    Card {
        Layout.fillWidth: true
        title: "Include in Hyprland"
        subtitle: "isleap-shell writes a separate Lua file for you to include. Your main config is left untouched."

        Text {
            Layout.fillWidth: true
            text: "Add this line to ~/.config/hypr/hypr-user.lua (or another Lua file your config already requires):"
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
            wrapMode: Text.WordWrap
        }

        StyledRect {
            Layout.fillWidth: true
            radius: 14
            color: Colors.surface_container_lowest
            implicitHeight: snippet.implicitHeight + 28

            Text {
                id: snippet
                anchors.fill: parent
                anchors.margins: 14
                text: "dofile(os.getenv(\"HOME\") .. \"/.config/isleap-shell/keybinds.lua\")"
                color: Colors.on_surface
                font.family: screenTokens.fonts.mono
                font.pixelSize: 12
                wrapMode: Text.WrapAnywhere
            }
        }

        Text {
            Layout.fillWidth: true
            text: Keybinds.outputPath
            color: Colors.outline
            font.family: screenTokens.fonts.mono
            font.pixelSize: 11
            elide: Text.ElideMiddle
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Actions"
        subtitle: "Edit a chord to rebind it. Clear a field to disable that binding; the default is shown in each description."

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            Repeater {
                model: Keybinds.actions

                delegate: SettingRow {
                    id: actionRow

                    required property var modelData

                    Layout.fillWidth: true
                    label: actionRow.modelData.label
                    description: actionRow.modelData.description + " Default: " + actionRow.modelData.defaultKey
                    icon: "keyboard"

                    SettingTextField {
                        implicitWidth: 190
                        maximumLength: 64
                        placeholderText: "Disabled"
                        text: Keybinds.keyFor(actionRow.modelData.id)
                        onEdited: value => Keybinds.setKey(actionRow.modelData.id, value)
                    }
                }
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Custom keybinds"
        subtitle: "Add your own key chord and command pairs. Each complete row is written as hl.bind(key, hl.dsp.exec_cmd(command))."

        Text {
            Layout.fillWidth: true
            visible: Keybinds.customKeybinds.length === 0
            text: "No custom keybinds yet."
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: Keybinds.customKeybinds

                delegate: RowLayout {
                    id: customRow

                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    spacing: 8

                    SettingTextBox {
                        Layout.preferredWidth: 190
                        Layout.minimumWidth: 170
                        placeholder: "SUPER + F1"
                        text: customRow.modelData.key
                        onAccepted: value => Keybinds.setCustomKey(customRow.index, value)
                    }

                    SettingTextBox {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 180
                        placeholder: "Command, e.g. firefox"
                        text: customRow.modelData.command
                        onAccepted: value => Keybinds.setCustomCommand(customRow.index, value)
                    }

                    IconButton {
                        diameter: 36
                        icon: "delete"
                        iconSize: 18
                        background: Colors.surface_container_highest
                        foreground: Colors.error
                        onClicked: Keybinds.removeCustom(customRow.index)
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            PillButton {
                text: "Add keybind"
                icon: "add"
                filled: true
                onClicked: Keybinds.addCustom()
            }

            Text {
                Layout.fillWidth: true
                text: "Press Enter or click away to save a row. Rows with a missing key or command are skipped in keybinds.lua."
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                wrapMode: Text.WordWrap
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Generated keybinds.lua"
        subtitle: "Rewritten automatically whenever a key changes."

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            MaterialIcon {
                icon: "check_circle"
                size: 16
                color: Colors.primary
            }

            Text {
                Layout.fillWidth: true
                text: Keybinds.outputPath
                color: Colors.on_surface
                font.family: screenTokens.fonts.mono
                font.pixelSize: 12
                elide: Text.ElideMiddle
            }

            Text {
                visible: Keybinds.saved
                text: "Saved"
                color: Colors.primary
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                font.weight: screenTokens.fonts.weightMedium
            }
        }

        StyledRect {
            Layout.fillWidth: true
            radius: 14
            color: Colors.surface_container_lowest
            implicitHeight: luaPreview.implicitHeight + 28

            Text {
                id: luaPreview
                anchors.fill: parent
                anchors.margins: 14
                text: Keybinds.luaText
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.mono
                font.pixelSize: 11
                lineHeight: 1.25
                wrapMode: Text.WrapAnywhere
            }
        }
    }
}
