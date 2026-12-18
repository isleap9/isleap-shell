import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Launcher wallpaper picker settings. The folder path is global-only and binds
// Config; grid columns, visible rows, card aspect and palette preview are
// per-monitor and edit the active scope through SettingsScope.config.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    signal chooseFolderRequested()

    readonly property var aspectOptions: [
        { value: "16:10", label: "16:10" },
        { value: "16:9", label: "16:9" },
        { value: "4:3", label: "4:3" },
        { value: "21:9", label: "21:9" },
        { value: "1:1", label: "1:1" }
    ]

    title: "Wallpaper picker"
    subtitle: "Images shown in the launcher's Wallpapers chip and :w / wall prefix. Thumbnails are decoded at grid size."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.wallpapers.dir"
        label: "Wallpaper folder"
        description: Wallpapers.listing
            ? "Scanning folder…"
            : "Folder browsed by the wallpaper grid. " + Wallpapers.images.length + " image" + (Wallpapers.images.length === 1 ? "" : "s") + " found."

        SettingTextField {
            implicitWidth: 220
            maximumLength: 512
            placeholderText: "~/Pictures/walls"
            text: Config.launcher.wallpapers.dir
            onEdited: value => Config.launcher.wallpapers.dir = value
            onAccepted: Wallpapers.refresh()
        }

        PillButton {
            text: "Choose folder"
            icon: "folder_open"
            filled: true
            onClicked: root.chooseFolderRequested()
        }

        PillButton {
            text: "Refresh"
            icon: "refresh"
            onClicked: Wallpapers.refresh()
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.wallpapers.columns"
        label: "Grid columns"
        description: "Number of wallpaper cards per row in the launcher grid."

        SettingsSlider {
            minimum: 2
            maximum: 6
            step: 1
            decimals: 0
            value: cfg.launcher.wallpapers.columns
            sliderWidth: 180
            onMoved: value => cfg.launcher.wallpapers.columns = Math.round(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.wallpapers.rows"
        label: "Visible rows"
        description: "Rows visible before the wallpaper grid scrolls."

        SettingsSlider {
            minimum: 1
            maximum: 4
            step: 1
            decimals: 0
            value: cfg.launcher.wallpapers.rows
            sliderWidth: 180
            onMoved: value => cfg.launcher.wallpapers.rows = Math.round(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.wallpapers.aspect"
        label: "Card aspect ratio"
        description: "Shape of the wallpaper thumbnails."

        SettingDropdown {
            implicitWidth: 150
            options: root.aspectOptions
            current: cfg.launcher.wallpapers.aspect
            onSelected: value => cfg.launcher.wallpapers.aspect = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.wallpapers.showPalettePreview"
        label: "Palette preview"
        description: "Show a small strip of the 4 Matugen colors when hovering or selecting a wallpaper."

        M3Switch {
            checked: cfg.launcher.wallpapers.showPalettePreview
            onToggled: checked => cfg.launcher.wallpapers.showPalettePreview = checked
        }
    }
}
