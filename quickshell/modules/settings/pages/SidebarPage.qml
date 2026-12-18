import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Sidebar settings: behaviour, hover/drag thresholds and the empty-state image
// shown when the notification sidebar has no items.
ColumnLayout {
    id: root
    readonly property var cfg: SettingsScope.config
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        Config.batchUpdate(() => {
            Config.sidebar.enabled = Defaults.sidebar.enabled;
            Config.sidebar.showOnHover = Defaults.sidebar.showOnHover;
            Config.sidebar.minHoverThreshold = Defaults.sidebar.minHoverThreshold;
            Config.sidebar.dragThreshold = Defaults.sidebar.dragThreshold;
            Config.paths.noNotifsPic = Defaults.paths.noNotifsPic;
        });
    }

    FilePicker {
        id: pictureDialog
        title: "Choose empty-state image"
        filterLabel: "Image files"
        filters: ["png", "jpg", "jpeg", "webp", "bmp", "gif", "jfif", "avif"]
        onAccepted: path => cfg.paths.noNotifsPic = path
    }

    Card {
        Layout.fillWidth: true
        title: "Sidebar behaviour"
        subtitle: "The notification sidebar slides out from the frame edge on this monitor."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "sidebar.enabled"
            label: "Enable sidebar"
            description: "Allow the notification sidebar to open from its frame edge."

            M3Switch {
                checked: cfg.sidebar.enabled
                onToggled: checked => cfg.sidebar.enabled = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "sidebar.showOnHover"
            label: "Show on hover"
            description: "Open the sidebar when hovering its edge of the frame."

            M3Switch {
                checked: cfg.sidebar.showOnHover
                onToggled: checked => cfg.sidebar.showOnHover = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "sidebar.minHoverThreshold"
            label: "Minimum hover threshold"
            description: "Height in pixels of the hover strip along the screen edge that opens the sidebar."

            SettingsSlider {
                minimum: 200
                maximum: 1000
                step: 10
                decimals: 0
                suffix: " px"
                value: cfg.sidebar.minHoverThreshold
                sliderWidth: 200
                onMoved: value => cfg.sidebar.minHoverThreshold = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "sidebar.dragThreshold"
            label: "Drag threshold"
            description: "Pixels dragged from the edge before the sidebar starts sliding open."

            SettingsSlider {
                minimum: 5
                maximum: 300
                step: 5
                decimals: 0
                suffix: " px"
                value: cfg.sidebar.dragThreshold
                sliderWidth: 200
                onMoved: value => cfg.sidebar.dragThreshold = Math.round(value)
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Empty state"
        subtitle: "Shown when there are no notifications to list in the sidebar."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "paths.noNotifsPic"
            label: "Empty-state image"
            description: "Path to a custom picture. Leave empty to use the default illustration."

            SettingTextField {
                implicitWidth: 260
                maximumLength: 512
                placeholderText: "Default illustration"
                text: cfg.paths.noNotifsPic
                onEdited: value => cfg.paths.noNotifsPic = value
            }

            PillButton {
                text: "Browse"
                icon: "folder_open"
                onClicked: pictureDialog.open()
            }

            PillButton {
                text: "Clear"
                icon: "close"
                interactive: String(cfg.paths.noNotifsPic ?? "").length > 0
                onClicked: cfg.paths.noNotifsPic = ""
            }
        }
    }
}
