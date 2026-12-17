import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Launcher settings: result count, filter chips, prefix modes and the
// wallpaper grid picker.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function resetPage(): void {
        Config.launcher.maxResults = Defaults.launcher.maxResults;
        Config.launcher.showChips = Defaults.launcher.showChips;
        Config.launcher.prefixes.actions = Defaults.launcher.prefixes.actions;
        Config.launcher.prefixes.calc = Defaults.launcher.prefixes.calc;
        Config.launcher.prefixes.emoji = Defaults.launcher.prefixes.emoji;
        Config.launcher.wallpapers.dir = Defaults.launcher.wallpapers.dir;
        Config.launcher.wallpapers.columns = Defaults.launcher.wallpapers.columns;
        Config.launcher.wallpapers.rows = Defaults.launcher.wallpapers.rows;
        Config.launcher.wallpapers.aspect = Defaults.launcher.wallpapers.aspect;
        Config.launcher.wallpapers.showPalettePreview = Defaults.launcher.wallpapers.showPalettePreview;
        Wallpapers.refresh();
    }

    FilePicker {
        id: folderDialog
        title: "Choose wallpaper folder"
        folderMode: true
        filterLabel: "Folder"
        onAccepted: path => {
            Config.launcher.wallpapers.dir = path;
            Wallpapers.refresh();
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Results"
        subtitle: "How many matches the launcher shows at once."

        SettingRow {
            Layout.fillWidth: true
            label: "Maximum results"
            description: "Number of result rows shown above the search field."

            SettingsSlider {
                minimum: 1
                maximum: 8
                step: 1
                decimals: 0
                value: Config.launcher.maxResults
                sliderWidth: 200
                onMoved: value => Config.launcher.maxResults = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Filter chips"
            description: "Show the All, Apps, Actions, Clipboard and Wallpapers chips."

            M3Switch {
                checked: Config.launcher.showChips
                onToggled: checked => Config.launcher.showChips = checked
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Prefix modes"
        subtitle: "Single-character prefixes switch the launcher into a mode. Clear a field to disable that mode."

        SettingRow {
            Layout.fillWidth: true
            label: "Actions prefix"
            description: "Show shell actions when the query starts with this character."

            SettingTextField {
                implicitWidth: 72
                maximumLength: 1
                placeholderText: ">"
                text: Config.launcher.prefixes.actions
                onEdited: value => Config.launcher.prefixes.actions = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Calculator prefix"
            description: "Evaluate math expressions with this prefix."

            SettingTextField {
                implicitWidth: 72
                maximumLength: 1
                placeholderText: "="
                text: Config.launcher.prefixes.calc
                onEdited: value => Config.launcher.prefixes.calc = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Emoji prefix"
            description: "Search the built-in emoji list with this prefix."

            SettingTextField {
                implicitWidth: 72
                maximumLength: 1
                placeholderText: ":"
                text: Config.launcher.prefixes.emoji
                onEdited: value => Config.launcher.prefixes.emoji = value
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Wallpaper picker"
        subtitle: "Images shown in the launcher's Wallpapers chip and :w / wall prefix. Thumbnails are decoded at grid size."

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: Wallpapers.folder
                    color: Colors.on_surface
                    font.family: screenTokens.fonts.mono
                    font.pixelSize: 12
                    elide: Text.ElideMiddle
                }

                Text {
                    Layout.fillWidth: true
                    text: Wallpapers.listing
                        ? "Scanning folder…"
                        : Wallpapers.images.length + " image" + (Wallpapers.images.length === 1 ? "" : "s") + " found"
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                }
            }

            PillButton {
                text: "Choose folder"
                icon: "folder_open"
                filled: true
                onClicked: folderDialog.open()
            }

            PillButton {
                text: "Refresh"
                icon: "refresh"
                onClicked: Wallpapers.refresh()
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Grid columns"
            description: "Number of wallpaper cards per row in the launcher grid."

            SettingsSlider {
                minimum: 2
                maximum: 6
                step: 1
                decimals: 0
                value: Config.launcher.wallpapers.columns
                sliderWidth: 180
                onMoved: value => Config.launcher.wallpapers.columns = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Visible rows"
            description: "Rows visible before the wallpaper grid scrolls."

            SettingsSlider {
                minimum: 1
                maximum: 4
                step: 1
                decimals: 0
                value: Config.launcher.wallpapers.rows
                sliderWidth: 180
                onMoved: value => Config.launcher.wallpapers.rows = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Card aspect ratio"
            description: "Shape of the wallpaper thumbnails."

            SettingDropdown {
                implicitWidth: 150
                options: [
                    { value: "16:10", label: "16:10" },
                    { value: "16:9", label: "16:9" },
                    { value: "4:3", label: "4:3" },
                    { value: "21:9", label: "21:9" },
                    { value: "1:1", label: "1:1" }
                ]
                current: Config.launcher.wallpapers.aspect
                onSelected: value => Config.launcher.wallpapers.aspect = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Palette preview"
            description: "Show a small strip of the 4 Matugen colors when hovering or selecting a wallpaper."

            M3Switch {
                checked: Config.launcher.wallpapers.showPalettePreview
                onToggled: checked => Config.launcher.wallpapers.showPalettePreview = checked
            }
        }
    }
}
