import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Appearance settings: user icon, CLI scheme/flavour/mode theme card, palette
// preview and per-app theming toggles. Wallpaper management lives on the
// Wallpaper page. Every control writes straight to Config and Wallpaper.qml
// runs `isleap scheme apply` live.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function resetPage(): void {
        Config.batchUpdate(() => {
            Config.appearance.mode = Defaults.appearance.mode;
            Config.appearance.schemeType = Defaults.appearance.schemeType;
            Config.appearance.schemeName = Defaults.appearance.schemeName;
            Config.appearance.schemeFlavour = Defaults.appearance.schemeFlavour;
            Config.appearance.contrast = Defaults.appearance.contrast;
            Config.appearance.avatar = Defaults.appearance.avatar;
            Config.theming.apply.quickshell = Defaults.themingApply.quickshell;
            Config.theming.apply.hyprland = Defaults.themingApply.hyprland;
            Config.theming.apply.kitty = Defaults.themingApply.kitty;
            Config.theming.apply.starship = Defaults.themingApply.starship;
            Config.theming.apply.gtkqt = Defaults.themingApply.gtkqt;
            Config.theming.apply.btop = Defaults.themingApply.btop;
        });
    }

    FilePicker {
        id: avatarDialog
        title: "Choose a user icon"
        filterLabel: "Image files"
        filters: ["png", "jpg", "jpeg", "webp", "bmp", "gif", "jfif", "avif"]
        onAccepted: path => Profile.setAvatar(path)
    }

    Card {
        Layout.fillWidth: true
        title: "User icon"
        subtitle: "Shown in the control center header. Leave empty to use the default person icon."

        RowLayout {
            Layout.fillWidth: true
            spacing: 16

            UserAvatar {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                diameter: 64
                iconSize: 34
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 3

                Text {
                    Layout.fillWidth: true
                    text: Profile.avatarPath.length > 0 ? Profile.avatarName : "Default icon"
                    color: Colors.on_surface
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.body
                    font.weight: screenTokens.fonts.weightMedium
                    elide: Text.ElideMiddle
                }

                Text {
                    Layout.fillWidth: true
                    text: Profile.avatarPath.length > 0
                        ? Profile.avatarPath
                        : "No image selected"
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                    elide: Text.ElideMiddle
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 8

                PillButton {
                    text: "Choose icon"
                    icon: "image"
                    filled: true
                    onClicked: avatarDialog.open()
                }

                PillButton {
                    text: "Remove"
                    icon: "delete"
                    interactive: Profile.avatarPath.length > 0
                    onClicked: Profile.clearAvatar()
                }
            }
        }
    }

    SchemeCard {
        Layout.fillWidth: true
    }

    Card {
        Layout.fillWidth: true
        title: "Palette preview"
        subtitle: "Live Material roles from the active scheme (colors.json)."

        PalettePreview {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Per-app theming"
        subtitle: "Choose which applications receive generated colors when the palette changes."

        SettingRow {
            Layout.fillWidth: true
            label: "Quickshell"
            description: "Shell palette (colors.json)."
            M3Switch {
                checked: Config.theming.apply.quickshell
                onToggled: checked => Config.theming.apply.quickshell = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Hyprland"
            description: "Window border colors."
            M3Switch {
                checked: Config.theming.apply.hyprland
                onToggled: checked => Config.theming.apply.hyprland = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Kitty"
            description: "Terminal color palette."
            M3Switch {
                checked: Config.theming.apply.kitty
                onToggled: checked => Config.theming.apply.kitty = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Starship"
            description: "Prompt palette."
            M3Switch {
                checked: Config.theming.apply.starship
                onToggled: checked => Config.theming.apply.starship = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "GTK / Qt"
            description: "Application theme colors and KDE scheme."
            M3Switch {
                checked: Config.theming.apply.gtkqt
                onToggled: checked => Config.theming.apply.gtkqt = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "btop"
            description: "System monitor theme."
            M3Switch {
                checked: Config.theming.apply.btop
                onToggled: checked => Config.theming.apply.btop = checked
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Not exposed in isleap"
        subtitle: "Transparency (appearance.transparency.*) and custom seed colour (appearance.customSeed) are not implemented or exposed as controls here."

        Text {
            Layout.fillWidth: true
            text: "The shell follows the generated Material palette from the active scheme; transparency and custom seed are not wired in isleap."
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.caption
            wrapMode: Text.WordWrap
        }
    }
}
