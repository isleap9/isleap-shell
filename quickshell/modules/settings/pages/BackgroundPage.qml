import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "background"
import "../SettingsDefaults.js" as Defaults

// Desktop background settings: background layer, clock, visualiser, wallpaper.
ColumnLayout {
    id: root
    readonly property var cfg: SettingsScope.config
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    spacing: 16

    readonly property var clockPositions: [
        { value: "top-left", label: "Top left" },
        { value: "top-center", label: "Top center" },
        { value: "top-right", label: "Top right" },
        { value: "middle-left", label: "Middle left" },
        { value: "middle-center", label: "Middle center" },
        { value: "middle-right", label: "Middle right" },
        { value: "bottom-left", label: "Bottom left" },
        { value: "bottom-center", label: "Bottom center" },
        { value: "bottom-right", label: "Bottom right" }
    ]
    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        Config.batchUpdate(() => {
            Config.background.enabled = Defaults.background.enabled;
            Config.background.wallpaperEnabled = Defaults.background.wallpaperEnabled;
            Config.background.wallpaperTransition = Defaults.background.wallpaperTransition;
            Config.background.desktopClock.enabled = Defaults.background.desktopClock.enabled;
            Config.background.desktopClock.scale = Defaults.background.desktopClock.scale;
            Config.background.desktopClock.position = Defaults.background.desktopClock.position;
            Config.background.desktopClock.invertColors = Defaults.background.desktopClock.invertColors;
            Config.background.desktopClock.background.enabled = Defaults.background.desktopClock.background.enabled;
            Config.background.desktopClock.background.opacity = Defaults.background.desktopClock.background.opacity;
            Config.background.desktopClock.shadow.enabled = Defaults.background.desktopClock.shadow.enabled;
            Config.background.desktopClock.shadow.opacity = Defaults.background.desktopClock.shadow.opacity;
            Config.background.desktopClock.shadow.blur = Defaults.background.desktopClock.shadow.blur;
            Config.background.visualiser.enabled = Defaults.background.visualiser.enabled;
            Config.background.visualiser.autoHide = Defaults.background.visualiser.autoHide;
            Config.background.visualiser.rounding = Defaults.background.visualiser.rounding;
            Config.background.visualiser.spacing = Defaults.background.visualiser.spacing;
            Config.background.visualiser.centerGap = Defaults.background.visualiser.centerGap;
        });
    }

    Card {
        Layout.fillWidth: true
        title: "Background layer"
        subtitle: "Extra background surfaces drawn behind windows on this monitor."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.enabled"
            label: "Enable background layer"
            description: "Allow the desktop clock and audio visualiser to draw on the background."

            M3Switch {
                checked: cfg.background.enabled
                onToggled: checked => cfg.background.enabled = checked
            }
        }
    }

    BackgroundRenderingCard {
        Layout.fillWidth: true
    }

    Card {
        Layout.fillWidth: true
        title: "Desktop clock"
        subtitle: "Large clock widget placed directly on the wallpaper."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.desktopClock.enabled"
            label: "Enable desktop clock"
            description: "Show the clock on the background layer."

            M3Switch {
                checked: cfg.background.desktopClock.enabled
                onToggled: checked => cfg.background.desktopClock.enabled = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.desktopClock.scale"
            label: "Scale"
            description: "Clock size multiplier relative to the screen height."

            SettingsSlider {
                minimum: 0.25
                maximum: 3
                step: 0.05
                decimals: 2
                value: cfg.background.desktopClock.scale
                sliderWidth: 200
                onMoved: value => cfg.background.desktopClock.scale = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.desktopClock.position"
            label: "Position"
            description: "Corner or edge of the screen where the clock sits."

            SettingDropdown {
                implicitWidth: 200
                options: root.clockPositions
                current: cfg.background.desktopClock.position
                onSelected: value => cfg.background.desktopClock.position = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.desktopClock.invertColors"
            label: "Invert colors"
            description: "Swap the clock text and plate colors."

            M3Switch {
                checked: cfg.background.desktopClock.invertColors
                onToggled: checked => cfg.background.desktopClock.invertColors = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.desktopClock.background.enabled"
            label: "Clock plate"
            description: "Draw a rounded plate behind the clock text."

            M3Switch {
                checked: cfg.background.desktopClock.background.enabled
                onToggled: checked => cfg.background.desktopClock.background.enabled = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.desktopClock.background.opacity"
            label: "Clock plate opacity"
            description: "Opacity of the plate behind the clock text."

            SettingsSlider {
                minimum: 0
                maximum: 1
                step: 0.05
                decimals: 2
                value: cfg.background.desktopClock.background.opacity
                sliderWidth: 200
                onMoved: value => cfg.background.desktopClock.background.opacity = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.desktopClock.shadow.enabled"
            label: "Clock shadow"
            description: "Draw a shadow behind the clock text."

            M3Switch {
                checked: cfg.background.desktopClock.shadow.enabled
                onToggled: checked => cfg.background.desktopClock.shadow.enabled = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.desktopClock.shadow.opacity"
            label: "Shadow opacity"
            description: "Strength of the clock text shadow."

            SettingsSlider {
                minimum: 0
                maximum: 1
                step: 0.05
                decimals: 2
                value: cfg.background.desktopClock.shadow.opacity
                sliderWidth: 200
                onMoved: value => cfg.background.desktopClock.shadow.opacity = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.desktopClock.shadow.blur"
            label: "Shadow blur"
            description: "Softness radius of the clock text shadow."

            SettingsSlider {
                minimum: 0
                maximum: 2
                step: 0.05
                decimals: 2
                value: cfg.background.desktopClock.shadow.blur
                sliderWidth: 200
                onMoved: value => cfg.background.desktopClock.shadow.blur = value
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Backdrop blur for the clock plate and visualiser is not supported on this shell; only plate and shadow opacity are applied."
            color: Colors.on_surface_variant
            font.family: root.screenTokens.fonts.ui
            font.pixelSize: root.screenTokens.fonts.caption
            wrapMode: Text.WordWrap
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Audio visualiser"
        subtitle: "Reactive bars that follow audio output on the background layer."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.visualiser.enabled"
            label: "Enable visualiser"
            description: "Show audio-reactive bars on the background."

            M3Switch {
                checked: cfg.background.visualiser.enabled
                onToggled: checked => cfg.background.visualiser.enabled = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.visualiser.autoHide"
            label: "Auto hide"
            description: "Hide the visualiser while no audio is playing."

            M3Switch {
                checked: cfg.background.visualiser.autoHide
                onToggled: checked => cfg.background.visualiser.autoHide = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.visualiser.rounding"
            label: "Bar rounding"
            description: "Corner rounding of each visualiser bar."

            SettingsSlider {
                minimum: 0
                maximum: 3
                step: 0.1
                decimals: 1
                value: cfg.background.visualiser.rounding
                sliderWidth: 200
                onMoved: value => cfg.background.visualiser.rounding = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.visualiser.spacing"
            label: "Bar spacing"
            description: "Gap between visualiser bars."

            SettingsSlider {
                minimum: 0
                maximum: 4
                step: 0.1
                decimals: 1
                value: cfg.background.visualiser.spacing
                sliderWidth: 200
                onMoved: value => cfg.background.visualiser.spacing = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "background.visualiser.centerGap"
            label: "Center gap"
            description: "Gap left in the middle of the visualiser bars."

            SettingsSlider {
                minimum: 0
                maximum: 0.8
                step: 0.05
                decimals: 2
                value: cfg.background.visualiser.centerGap
                sliderWidth: 200
                onMoved: value => cfg.background.visualiser.centerGap = value
            }
        }
    }
}
