import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.editors
import "../../../services/AssetPaths.js" as AssetPaths
import "../SettingsDefaults.js" as Defaults

// Default applications and bar logo. Global-only settings edited directly on
// Config; the app lists are argv commands consumed by shell actions.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    readonly property string logoUrl: AssetPaths.assetUrl(Config.general.logo, Quickshell.env("HOME"))

    spacing: 16

    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        Config.batchUpdate(() => {
            Config.general.apps.terminal = Defaults.general.apps.terminal.slice();
            Config.general.apps.audio = Defaults.general.apps.audio.slice();
            Config.general.apps.playback = Defaults.general.apps.playback.slice();
            Config.general.apps.explorer = Defaults.general.apps.explorer.slice();
            Config.general.logo = Defaults.general.logo;
        });
    }

    FilePicker {
        id: logoDialog
        title: "Choose bar logo"
        filterLabel: "Image files"
        filters: ["png", "jpg", "jpeg", "webp", "svg", "bmp", "gif", "jfif", "avif"]
        onAccepted: path => Config.general.logo = path
    }

    Card {
        Layout.fillWidth: true
        title: "Default applications"
        subtitle: "Application launchers used by shell actions and pickers. Each list is an argv command: the first entry is the executable and the remaining entries are arguments."

        SettingRow {
            Layout.fillWidth: true
            label: "Terminal"
            description: "Terminal emulator, for example foot."

            StringListEditor {
                Layout.preferredWidth: 340
                placeholder: "Add argument"
                addLabel: "Add"
                value: Config.general.apps.terminal
                onEdited: list => Config.general.apps.terminal = list
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Audio"
            description: "Audio control application, for example pwvucontrol."

            StringListEditor {
                Layout.preferredWidth: 340
                placeholder: "Add argument"
                addLabel: "Add"
                value: Config.general.apps.audio
                onEdited: list => Config.general.apps.audio = list
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Playback"
            description: "Media player, for example mpv."

            StringListEditor {
                Layout.preferredWidth: 340
                placeholder: "Add argument"
                addLabel: "Add"
                value: Config.general.apps.playback
                onEdited: list => Config.general.apps.playback = list
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "File explorer"
            description: "File manager application, for example thunar."

            StringListEditor {
                Layout.preferredWidth: 340
                placeholder: "Add argument"
                addLabel: "Add"
                value: Config.general.apps.explorer
                onEdited: list => Config.general.apps.explorer = list
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Bar logo"
        subtitle: "Image shown in the bar's launcher slot. When empty, the shell uses the Arch logo on Arch Linux or a generic computer icon."

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            StyledRect {
                visible: root.logoUrl.length > 0
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                radius: 20
                color: Colors.surface_container_highest

                Image {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    source: root.logoUrl
                    sourceSize: Qt.size(56, 56)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: "Logo image"
                    color: Colors.on_surface
                    font.family: root.screenTokens.fonts.ui
                    font.pixelSize: root.screenTokens.fonts.body
                }

                Text {
                    Layout.fillWidth: true
                    text: "Path to an image file. Resetting or clearing the field restores the default shell logo."
                    color: Colors.on_surface_variant
                    font.family: root.screenTokens.fonts.ui
                    font.pixelSize: root.screenTokens.fonts.caption
                    wrapMode: Text.WordWrap
                }
            }

            SettingTextField {
                implicitWidth: 200
                maximumLength: 512
                placeholderText: "Default shell logo"
                text: Config.general.logo
                onEdited: value => Config.general.logo = value
            }

            PillButton {
                text: "Browse"
                icon: "folder_open"
                onClicked: logoDialog.open()
            }

            PillButton {
                text: "Clear"
                icon: "close"
                interactive: String(Config.general.logo ?? "").length > 0
                onClicked: Config.general.logo = ""
            }
        }
    }
}
