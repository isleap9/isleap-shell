import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Dashboard media mini card artwork for this monitor: the optional GIF shown
// on the main tab and the beat-derived speed adjustment. Both rows edit the
// active scope through SettingsScope.config.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Media"
    subtitle: "Dashboard media mini card artwork on this monitor. Leave the GIF path empty to show no GIF."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "paths.mediaGif"
        label: "Media GIF path"
        description: "Path to an animated GIF shown on the dashboard media card. Supports ~/ paths and file:// URLs; leave empty to hide the GIF."

        SettingTextField {
            implicitWidth: 240
            maximumLength: 512
            placeholderText: "~/Pictures/media.gif"
            text: cfg.paths.mediaGif
            onEdited: value => cfg.paths.mediaGif = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "general.mediaGifSpeedAdjustment"
        label: "GIF speed adjustment"
        description: "Divides the beat tracker BPM to set the GIF playback speed: Audio.beatTracker.bpm / max(1, value). Higher values pulse slower."

        SettingsSlider {
            minimum: 50
            maximum: 2000
            step: 10
            decimals: 0
            value: cfg.general.mediaGifSpeedAdjustment
            sliderWidth: 200
            onMoved: value => cfg.general.mediaGifSpeedAdjustment = Math.round(value)
        }
    }
}
