import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.editors
import "../SettingsDefaults.js" as Defaults

// Session settings: power menu behaviour, action icons, argv commands and the
// session GIF. All rows edit the active scope through SettingsScope.config.
ColumnLayout {
    id: root
    readonly property var cfg: SettingsScope.config
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        Config.batchUpdate(() => {
            Config.session.enabled = Defaults.session.enabled;
            Config.session.dragThreshold = Defaults.session.dragThreshold;
            Config.session.vimKeybinds = Defaults.session.vimKeybinds;
            Config.session.icons.logout = Defaults.session.icons.logout;
            Config.session.icons.shutdown = Defaults.session.icons.shutdown;
            Config.session.icons.hibernate = Defaults.session.icons.hibernate;
            Config.session.icons.reboot = Defaults.session.icons.reboot;
            Config.session.commands.logout = Defaults.session.commands.logout.slice();
            Config.session.commands.shutdown = Defaults.session.commands.shutdown.slice();
            Config.session.commands.hibernate = Defaults.session.commands.hibernate.slice();
            Config.session.commands.reboot = Defaults.session.commands.reboot.slice();
            Config.paths.sessionGif = Defaults.paths.sessionGif;
            Config.general.sessionGifSpeed = Defaults.general.sessionGifSpeed;
        });
    }

    FilePicker {
        id: gifDialog
        title: "Choose session GIF"
        filterLabel: "GIF images"
        filters: ["gif"]
        onAccepted: path => cfg.paths.sessionGif = path
    }

    Card {
        Layout.fillWidth: true
        title: "Power menu behaviour"
        subtitle: "Session controls for the power menu drawer on this monitor."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "session.enabled"
            label: "Enable session controls"
            description: "Allow the power menu drawer to open from the bar or IPC."

            M3Switch {
                checked: cfg.session.enabled
                onToggled: checked => cfg.session.enabled = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "session.dragThreshold"
            label: "Drag threshold"
            description: "Pixels dragged down on the power menu before it starts closing."

            SettingsSlider {
                minimum: 5
                maximum: 200
                step: 5
                decimals: 0
                suffix: " px"
                value: cfg.session.dragThreshold
                sliderWidth: 200
                onMoved: value => cfg.session.dragThreshold = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "session.vimKeybinds"
            label: "Vim keybinds"
            description: "Use Ctrl+J/K or Ctrl+N/P to move focus between power actions."

            M3Switch {
                checked: cfg.session.vimKeybinds
                onToggled: checked => cfg.session.vimKeybinds = checked
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Power menu icons"
        subtitle: "Material Symbols Rounded names used for each action in the power menu."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "session.icons.logout"
            label: "Log out icon"
            description: "Icon shown on the log out action."

            SettingTextField {
                implicitWidth: 200
                maximumLength: 64
                placeholderText: "logout"
                text: cfg.session.icons.logout
                onEdited: value => cfg.session.icons.logout = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "session.icons.shutdown"
            label: "Shut down icon"
            description: "Icon shown on the shut down action."

            SettingTextField {
                implicitWidth: 200
                maximumLength: 64
                placeholderText: "power_settings_new"
                text: cfg.session.icons.shutdown
                onEdited: value => cfg.session.icons.shutdown = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "session.icons.hibernate"
            label: "Hibernate icon"
            description: "Icon shown on the hibernate action."

            SettingTextField {
                implicitWidth: 200
                maximumLength: 64
                placeholderText: "downloading"
                text: cfg.session.icons.hibernate
                onEdited: value => cfg.session.icons.hibernate = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "session.icons.reboot"
            label: "Reboot icon"
            description: "Icon shown on the reboot action."

            SettingTextField {
                implicitWidth: 200
                maximumLength: 64
                placeholderText: "cached"
                text: cfg.session.icons.reboot
                onEdited: value => cfg.session.icons.reboot = value
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Power commands"
        subtitle: "Each action runs an argv command on this monitor. The first token is the executable and the rest are arguments; an empty list disables running that action's command."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "session.commands.logout"
            label: "Log out command"
            description: "Argument tokens, for example: loginctl terminate-session."

            StringListEditor {
                Layout.preferredWidth: 340
                placeholder: "Add argument"
                addLabel: "Add"
                value: cfg.session.commands.logout
                onEdited: list => cfg.session.commands.logout = list
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "session.commands.shutdown"
            label: "Shut down command"
            description: "Argument tokens, for example: systemctl poweroff."

            StringListEditor {
                Layout.preferredWidth: 340
                placeholder: "Add argument"
                addLabel: "Add"
                value: cfg.session.commands.shutdown
                onEdited: list => cfg.session.commands.shutdown = list
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "session.commands.hibernate"
            label: "Hibernate command"
            description: "Argument tokens, for example: systemctl hibernate."

            StringListEditor {
                Layout.preferredWidth: 340
                placeholder: "Add argument"
                addLabel: "Add"
                value: cfg.session.commands.hibernate
                onEdited: list => cfg.session.commands.hibernate = list
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "session.commands.reboot"
            label: "Reboot command"
            description: "Argument tokens, for example: systemctl reboot."

            StringListEditor {
                Layout.preferredWidth: 340
                placeholder: "Add argument"
                addLabel: "Add"
                value: cfg.session.commands.reboot
                onEdited: list => cfg.session.commands.reboot = list
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Session GIF"
        subtitle: "Animated image shown beside the power actions on this monitor."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "paths.sessionGif"
            label: "GIF path"
            description: "Path to a GIF image. Leave empty to hide the GIF."

            SettingTextField {
                implicitWidth: 220
                maximumLength: 512
                placeholderText: "~/Pictures/session.gif"
                text: cfg.paths.sessionGif
                onEdited: value => cfg.paths.sessionGif = value
            }

            PillButton {
                text: "Browse"
                icon: "folder_open"
                onClicked: gifDialog.open()
            }

            PillButton {
                text: "Clear"
                icon: "close"
                interactive: String(cfg.paths.sessionGif ?? "").length > 0
                onClicked: cfg.paths.sessionGif = ""
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "general.sessionGifSpeed"
            label: "GIF speed"
            description: "Playback speed multiplier for the session GIF."

            SettingsSlider {
                minimum: 0.1
                maximum: 2
                step: 0.05
                decimals: 2
                suffix: "×"
                value: cfg.general.sessionGifSpeed
                sliderWidth: 200
                onMoved: value => cfg.general.sessionGifSpeed = value
            }
        }
    }
}
