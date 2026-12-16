import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// About page: shell identity, credits and dependency availability.
ColumnLayout {
    id: root

    spacing: 16

    readonly property var dependencies: [
        { cmd: "qs", name: "Quickshell", purpose: "Shell runtime and QML host" },
        { cmd: "hyprctl", name: "Hyprland", purpose: "Compositor, workspaces and IPC" },
        { cmd: "matugen", name: "Matugen", purpose: "Material You palette generation" },
        { cmd: "awww-daemon", name: "awww", purpose: "Wallpaper daemon" },
        { cmd: "brightnessctl", name: "brightnessctl", purpose: "Laptop backlight control" },
        { cmd: "ddcutil", name: "ddcutil", purpose: "External monitor brightness (optional)" },
        { cmd: "hyprlock", name: "hyprlock", purpose: "Lock screen" },
        { cmd: "hyprsunset", name: "hyprsunset", purpose: "Night light" },
        { cmd: "playerctl", name: "playerctl", purpose: "Media key actions" },
        { cmd: "wpctl", name: "wireplumber", purpose: "PipeWire CLI volume keys" },
        { cmd: "gsettings", name: "glib2", purpose: "GTK theme and dark mode settings" },
        { cmd: "fc-list", name: "fontconfig", purpose: "Font lookup" },
        { cmd: "kitty", name: "kitty", purpose: "Terminal theming (optional)" },
        { cmd: "starship", name: "starship", purpose: "Prompt theming (optional)" },
        { cmd: "btop", name: "btop", purpose: "System monitor theming (optional)" }
    ]

    property var installed: ({})
    property bool checking: false

    function checkDependencies(): void {
        if (probe.running)
            return;
        root.checking = true;
        const commands = root.dependencies.map(dep => dep.cmd).join(" ");
        probe.command = [
            "bash",
            "-c",
            "for c in " + commands + "; do if command -v \"$c\" >/dev/null 2>&1; then printf '%s=1\\n' \"$c\"; else printf '%s=0\\n' \"$c\"; fi; done"
        ];
        probe.running = true;
    }

    Component.onCompleted: root.checkDependencies()

    Process {
        id: probe
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {};
                const lines = String(this.text || "").split("\n");
                for (const line of lines) {
                    const trimmed = line.trim();
                    if (!trimmed)
                        continue;
                    const parts = trimmed.split("=");
                    if (parts.length === 2)
                        map[parts[0]] = parts[1] === "1";
                }
                root.installed = map;
            }
        }
        onExited: (exitCode, exitStatus) => {
            root.checking = false;
        }
    }

    Card {
        Layout.fillWidth: true

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            Layout.bottomMargin: 4
            spacing: 18

            StyledRect {
                Layout.preferredWidth: 72
                Layout.preferredHeight: 72
                Layout.alignment: Qt.AlignVCenter
                radius: 36
                color: Colors.primary_container

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: "desktop_windows"
                    size: 34
                    color: Colors.on_primary_container
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    text: "isleap-shell"
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 22
                    font.weight: Appearance.fonts.weightMedium
                }

                Text {
                    Layout.fillWidth: true
                    text: "A Material You, frame-based desktop shell for Hyprland."
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                    wrapMode: Text.WordWrap
                }

                Text {
                    Layout.fillWidth: true
                    text: "Version 0.1.0 · Quickshell / Qt 6 QML"
                    color: Colors.outline
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.caption
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Config: " + Config.configPath + " · Palette: " + Colors.colorsPath
            color: Colors.outline
            font.family: Appearance.fonts.mono
            font.pixelSize: 11
            wrapMode: Text.WrapAnywhere
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Dependencies"
        subtitle: "Commands found on PATH. Optional apps only matter for per-app theming."

        RowLayout {
            Layout.fillWidth: true

            Text {
                Layout.fillWidth: true
                text: root.checking ? "Checking…" : "Detected from the current PATH"
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.caption
            }

            PillButton {
                text: "Check again"
                icon: "refresh"
                interactive: !root.checking
                onClicked: root.checkDependencies()
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: root.dependencies

                delegate: SettingRow {
                    id: depRow

                    required property var modelData
                    readonly property bool found: root.installed[depRow.modelData.cmd] === true

                    Layout.fillWidth: true
                    label: depRow.modelData.name
                    description: depRow.modelData.purpose
                    icon: depRow.found ? "check_circle" : "radio_button_unchecked"

                    RowLayout {
                        spacing: 6

                        MaterialIcon {
                            icon: depRow.found ? "check_circle" : "cancel"
                            size: 16
                            color: depRow.found ? Colors.primary : Colors.outline
                        }

                        Text {
                            text: depRow.found ? "Installed" : "Missing"
                            color: depRow.found ? Colors.on_surface_variant : Colors.outline
                            font.family: Appearance.fonts.ui
                            font.pixelSize: Appearance.fonts.caption
                            font.weight: Appearance.fonts.weightMedium
                        }
                    }
                }
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Credits"
        subtitle: "Design inspiration and licensing"

        Text {
            Layout.fillWidth: true
            text: "isleap-shell is inspired by end-4/dots-hyprland and caelestia-dots/shell, both GPL-3.0. The shell code here is written fresh for this setup; only their architecture and design ideas were used as reference."
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.secondary
            wrapMode: Text.WordWrap
            lineHeight: 1.25
        }
    }
}
