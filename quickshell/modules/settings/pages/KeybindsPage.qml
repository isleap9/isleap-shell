import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Keybind settings: edit shell action keys and show the generated Lua file.
// The generated file is separate; main Hyprland configs are never modified.
ColumnLayout {
    id: root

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
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.secondary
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
                font.family: Appearance.fonts.mono
                font.pixelSize: 12
                wrapMode: Text.WrapAnywhere
            }
        }

        Text {
            Layout.fillWidth: true
            text: Keybinds.outputPath
            color: Colors.outline
            font.family: Appearance.fonts.mono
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
                font.family: Appearance.fonts.mono
                font.pixelSize: 12
                elide: Text.ElideMiddle
            }

            Text {
                visible: Keybinds.saved
                text: "Saved"
                color: Colors.primary
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.caption
                font.weight: Appearance.fonts.weightMedium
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
                font.family: Appearance.fonts.mono
                font.pixelSize: 11
                lineHeight: 1.25
                wrapMode: Text.WrapAnywhere
            }
        }
    }
}
