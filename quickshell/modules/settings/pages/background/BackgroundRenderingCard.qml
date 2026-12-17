import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../../../../services/WallpaperTransition.js" as WallpaperTransition

// Per-monitor in-shell wallpaper controls. Rows edit the active scope's config
// through SettingsScope: Global edits Config, monitor scope edits Config.forScreen.
// The wallpaper selection itself stays global (appearance.wallpaper).
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Wallpaper rendering"
    subtitle: "In-shell rendering draws the wallpaper on this monitor only when both the background layer (background.enabled) and In-shell wallpaper are enabled. Disabling either falls back to awww for still images and the legacy video window for video and GIF wallpapers. The selected wallpaper stays global (appearance.wallpaper). Global wallpaper selection and the global rendering controls live in Settings → Wallpaper."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "background.wallpaperEnabled"
        label: "In-shell wallpaper"
        description: "Render static, video and GIF wallpapers inside the shell on this monitor with transitions. Requires the background layer (background.enabled); when off, still images use awww and video/GIF use the legacy video window."

        M3Switch {
            checked: cfg.background.wallpaperEnabled
            onToggled: checked => cfg.background.wallpaperEnabled = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "background.wallpaperTransition"
        label: "Transition"
        description: "Animation used when the wallpaper changes on this monitor. Unsupported transition names are shown as and fall back to Crossfade."

        SettingDropdown {
            implicitWidth: 180
            options: WallpaperTransition.options
            current: WallpaperTransition.normalize(cfg.background.wallpaperTransition)
            onSelected: value => cfg.background.wallpaperTransition = value
        }
    }
}
