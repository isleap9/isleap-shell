import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Appearance settings: wallpaper, mode, scheme type, contrast, palette
// preview and per-app theming toggles. Every control writes straight to
// Config, and Wallpaper.qml regenerates Matugen output live.
ColumnLayout {
    id: root

    spacing: 16

    function resetPage(): void {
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
    }

    readonly property var schemeTypes: [
        { value: "scheme-tonal-spot", label: "Tonal Spot" },
        { value: "scheme-vibrant", label: "Vibrant" },
        { value: "scheme-expressive", label: "Expressive" },
        { value: "scheme-fidelity", label: "Fidelity" },
        { value: "scheme-content", label: "Content" },
        { value: "scheme-neutral", label: "Neutral" },
        { value: "scheme-monochrome", label: "Monochrome" },
        { value: "scheme-rainbow", label: "Rainbow" },
        { value: "scheme-fruit-salad", label: "Fruit Salad" },
        { value: "scheme-smart", label: "Smart" }
    ]

    FilePicker {
        id: wallpaperDialog
        title: "Choose a wallpaper"
        filterLabel: "Image files"
        filters: ["png", "jpg", "jpeg", "webp", "bmp", "gif", "jfif", "avif"]
        onAccepted: path => Wallpaper.setWallpaper(path)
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
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.body
                    font.weight: Appearance.fonts.weightMedium
                    elide: Text.ElideMiddle
                }

                Text {
                    Layout.fillWidth: true
                    text: Profile.avatarPath.length > 0
                        ? Profile.avatarPath
                        : "No image selected"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.caption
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

    Card {
        Layout.fillWidth: true
        title: "Wallpaper"
        subtitle: "The image is set with awww and used by Matugen to generate the material palette."

        RowLayout {
            Layout.fillWidth: true
            spacing: 18

            StyledRect {
                Layout.preferredWidth: 168
                Layout.preferredHeight: 102
                radius: 18
                color: Colors.surface_container_highest
                clip: true

                Image {
                    anchors.fill: parent
                    anchors.margins: 1
                    visible: Wallpaper.wallpaper.length > 0
                    source: Wallpaper.sourceUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: Wallpaper.wallpaper.length === 0
                    icon: "wallpaper"
                    size: 34
                    color: Colors.outline
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    text: Wallpaper.fileName.length > 0 ? Wallpaper.fileName : "No wallpaper selected"
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 16
                    font.weight: Appearance.fonts.weightMedium
                    elide: Text.ElideMiddle
                }

                Text {
                    Layout.fillWidth: true
                    text: Wallpaper.wallpaper.length > 0
                        ? Wallpaper.wallpaper
                        : "Choose an image to generate a palette from it."
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.caption
                    elide: Text.ElideMiddle
                }

                Text {
                    Layout.fillWidth: true
                    visible: Wallpaper.busy
                    text: "Generating palette…"
                    color: Colors.primary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.caption
                }

                RowLayout {
                    Layout.topMargin: 8
                    spacing: 8

                    PillButton {
                        text: "Choose wallpaper"
                        icon: "image"
                        filled: true
                        onClicked: wallpaperDialog.open()
                    }

                    PillButton {
                        text: "Regenerate"
                        icon: "refresh"
                        interactive: Wallpaper.wallpaper.length > 0
                        onClicked: Wallpaper.regenerate()
                    }
                }
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Theme"
        subtitle: "Mode, palette style and contrast are applied by regenerating the palette."

        SettingRow {
            Layout.fillWidth: true
            label: "Mode"
            description: "Dark or light Material surface palette."

            Segmented {
                options: [
                    { value: "dark", label: "Dark" },
                    { value: "light", label: "Light" }
                ]
                value: Config.appearance.mode
                onSelected: value => Config.appearance.mode = value
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Scheme type"
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.body
            }

            Text {
                Layout.fillWidth: true
                text: "Material color generation style used by Matugen."
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.caption
                wrapMode: Text.WordWrap
            }

            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 2
                spacing: 8

                Repeater {
                    model: root.schemeTypes

                    delegate: Chip {
                        required property var modelData
                        label: modelData.label
                        selected: Config.appearance.schemeType === modelData.value
                        onClicked: Config.appearance.schemeType = modelData.value
                    }
                }
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Contrast"
            description: "Boost or soften color separation (-1 to 1)."

            SettingsSlider {
                minimum: -1
                maximum: 1
                step: 0.05
                decimals: 2
                signedValue: true
                value: Config.appearance.contrast
                sliderWidth: 200
                onMoved: value => Config.appearance.contrast = value
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Palette preview"
        subtitle: "Live Material roles loaded from Matugen's colors.json."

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
}
