import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// CLI settings backed by ~/.config/isleap-shell/cli.json. Only the hooks,
// recorder args and summary are edited here; workspace toggles and resizer
// rules stay in cli.json and are preserved by CliConfig's helper.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function resetPage(): void {
        CliConfig.reset();
    }

    Card {
        Layout.fillWidth: true
        title: "Post-hooks"
        subtitle: "Shell commands run by the isleap CLI after it applies colours or changes the wallpaper."

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Theme post-hook"
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
            }

            Text {
                Layout.fillWidth: true
                text: "Runs after every scheme apply. Environment: SCHEME_NAME, SCHEME_FLAVOUR, SCHEME_MODE, SCHEME_VARIANT and SCHEME_COLOURS."
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                wrapMode: Text.WordWrap
            }

            SettingTextBox {
                Layout.fillWidth: true
                placeholder: "e.g. pkill -USR1 kitty"
                text: CliConfig.themePostHook
                onAccepted: value => CliConfig.setThemePostHook(value)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Wallpaper post-hook"
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
            }

            Text {
                Layout.fillWidth: true
                text: "Runs after a wallpaper change. Environment adds WALLPAPER_PATH, THUMBNAIL_PATH and the SCHEME_* values."
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                wrapMode: Text.WordWrap
            }

            SettingTextBox {
                Layout.fillWidth: true
                placeholder: "e.g. notify-send \"Wallpaper updated\""
                text: CliConfig.wallpaperPostHook
                onAccepted: value => CliConfig.setWallpaperPostHook(value)
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Screen recorder"
        subtitle: "Options passed to isleap record for gpu-screen-recorder."

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Extra arguments"
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
            }

            Text {
                Layout.fillWidth: true
                text: "Shell-style quoting, e.g. -k h264 -q high or -a default_output. Leave empty for CLI defaults."
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                wrapMode: Text.WordWrap
            }

            SettingTextBox {
                Layout.fillWidth: true
                placeholder: "Extra gpu-screen-recorder arguments"
                text: CliConfig.recordExtraArgsText
                onAccepted: value => CliConfig.setRecordExtraArgs(value)
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "CLI configuration"
        subtitle: "Shared by isleap, isleap scheme, isleap wallpaper, isleap record and isleap toggle."

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                Layout.fillWidth: true
                text: CliConfig.path
                color: Colors.on_surface
                font.family: screenTokens.fonts.mono
                font.pixelSize: 12
                elide: Text.ElideMiddle
            }

            Text {
                Layout.fillWidth: true
                text: "Special-workspace toggles: "
                    + (CliConfig.toggleGroups > 0 ? CliConfig.toggleGroups + " group" + (CliConfig.toggleGroups === 1 ? "" : "s") + " in cli.json" : "CLI defaults")
                    + " · Resizer rules: "
                    + (CliConfig.resizerRules > 0 ? CliConfig.resizerRules + " custom" : "CLI defaults")
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                wrapMode: Text.WordWrap
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Post-hooks and recorder arguments on this page are saved atomically and never overwrite workspace toggles or resizer rules in cli.json."
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.caption
            wrapMode: Text.WordWrap
        }
    }
}
