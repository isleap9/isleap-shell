import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Bar settings: edge picker with live preview, thickness, frame thickness,
// auto-hide, module visibility/order, workspace style and clock format.
ColumnLayout {
    id: root

    spacing: 16

    readonly property var knownModules: [
        "launcher", "workspaces", "activeWindow", "spacer", "tray", "status", "clock", "power"
    ]

    readonly property var moduleMeta: ({
        launcher: { label: "Launcher", icon: "apps", description: "Open the launcher drawer." },
        workspaces: { label: "Workspaces", icon: "workspaces", description: "Workspace switcher capsule." },
        activeWindow: { label: "Active window", icon: "web_asset", description: "Icon of the focused window." },
        spacer: { label: "Spacer", icon: "space_bar", description: "Expands to push the modules apart." },
        tray: { label: "System tray", icon: "widgets", description: "Status icons from tray applications." },
        status: { label: "Status", icon: "wifi", description: "Wi-Fi, Bluetooth, volume and battery status." },
        clock: { label: "Clock", icon: "schedule", description: "Time and optional date." },
        power: { label: "Power", icon: "power_settings_new", description: "Opens the session actions." }
    })

    readonly property var moduleOrder: root.buildModuleOrder()

    function buildModuleOrder(): var {
        const current = Config.bar.modules ?? [];
        const result = [];
        for (const name of current) {
            if (root.knownModules.includes(name) && !result.includes(name))
                result.push(name);
        }
        for (const name of root.knownModules) {
            if (result.includes(name))
                continue;
            if (name === "tray") {
                const statusIndex = result.indexOf("status");
                if (statusIndex !== -1) {
                    result.splice(statusIndex, 0, name);
                    continue;
                }
            }
            result.push(name);
        }
        return result;
    }

    function isModuleEnabled(name: string): bool {
        return !(Config.bar.disabled ?? []).includes(name);
    }

    function setModuleEnabled(name: string, enabled: bool): void {
        const disabled = (Config.bar.disabled ?? []).slice();
        const index = disabled.indexOf(name);
        if (!enabled && index === -1)
            disabled.push(name);
        else if (enabled && index !== -1)
            disabled.splice(index, 1);
        Config.bar.disabled = disabled;
    }

    function moveModule(index: int, delta: int): void {
        const order = root.buildModuleOrder();
        const target = index + delta;
        if (target < 0 || target >= order.length)
            return;
        const next = order.slice();
        const item = next.splice(index, 1)[0];
        next.splice(target, 0, item);
        Config.bar.modules = next;
    }

    function resetPage(): void {
        Config.bar.edge = Defaults.bar.edge;
        Config.bar.thickness = Defaults.bar.thickness;
        Config.bar.autoHide = Defaults.bar.autoHide;
        Config.bar.modules = Defaults.bar.modules.slice();
        Config.bar.disabled = Defaults.bar.disabled.slice();
        Config.bar.workspaceStyle = Defaults.bar.workspaceStyle;
        Config.bar.workspaceCount = Defaults.bar.workspaceCount;
        Config.bar.clockFormat = Defaults.bar.clockFormat;
        Config.bar.showDate = Defaults.bar.showDate;
        Config.appearance.frameThickness = Defaults.appearance.frameThickness;
    }

    Card {
        Layout.fillWidth: true
        title: "Bar edge"
        subtitle: "Choose which screen edge hosts the bar. The bar and reserved window space move instantly."

        BarEdgePreview {
            Layout.alignment: Qt.AlignHCenter
            edge: Config.bar.edge
            onEdgePicked: edge => Config.bar.edge = edge
        }

        Segmented {
            Layout.alignment: Qt.AlignHCenter
            options: [
                { value: "left", label: "Left" },
                { value: "top", label: "Top" },
                { value: "right", label: "Right" },
                { value: "bottom", label: "Bottom" }
            ]
            value: Config.bar.edge
            onSelected: value => Config.bar.edge = value
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Bar & frame"
        subtitle: "Sizes apply live to the frame cutout and its exclusive zones."

        SettingRow {
            Layout.fillWidth: true
            label: "Bar thickness"
            description: "Width of the bar strip on its edge."

            SettingsSlider {
                minimum: 44
                maximum: 96
                step: 2
                decimals: 0
                suffix: " px"
                value: Config.bar.thickness
                sliderWidth: 200
                onMoved: value => Config.bar.thickness = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Frame thickness"
            description: "Border around the desktop on the other three edges."

            SettingsSlider {
                minimum: 4
                maximum: 24
                step: 1
                decimals: 0
                suffix: " px"
                value: Config.appearance.frameThickness
                sliderWidth: 200
                onMoved: value => Config.appearance.frameThickness = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Auto-hide"
            description: "Hide the bar modules until the pointer touches its edge."

            M3Switch {
                checked: Config.bar.autoHide
                onToggled: checked => Config.bar.autoHide = checked
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Modules"
        subtitle: "Toggle modules and change their order. Changes appear on the bar immediately."

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            Repeater {
                model: root.moduleOrder

                delegate: SettingRow {
                    id: moduleRow

                    required property string modelData
                    required property int index
                    readonly property var meta: root.moduleMeta[moduleRow.modelData] || {
                        label: moduleRow.modelData,
                        icon: "extension",
                        description: ""
                    }

                    Layout.fillWidth: true
                    label: moduleRow.meta.label
                    description: moduleRow.meta.description
                    icon: moduleRow.meta.icon

                    IconButton {
                        diameter: 32
                        iconSize: 18
                        icon: "arrow_upward"
                        background: Colors.surface_container_highest
                        foreground: Colors.on_surface_variant
                        enabled: moduleRow.index > 0
                        onClicked: root.moveModule(moduleRow.index, -1)
                    }

                    IconButton {
                        diameter: 32
                        iconSize: 18
                        icon: "arrow_downward"
                        background: Colors.surface_container_highest
                        foreground: Colors.on_surface_variant
                        enabled: moduleRow.index < root.moduleOrder.length - 1
                        onClicked: root.moveModule(moduleRow.index, 1)
                    }

                    M3Switch {
                        checked: root.isModuleEnabled(moduleRow.modelData)
                        onToggled: checked => root.setModuleEnabled(moduleRow.modelData, checked)
                    }
                }
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Workspaces & clock"
        subtitle: "Workspace capsule style, count and clock formatting."

        SettingRow {
            Layout.fillWidth: true
            label: "Workspace style"
            description: "Indicator style inside the workspace capsule."

            Segmented {
                options: [
                    { value: "pills", label: "Pills" },
                    { value: "dots", label: "Dots" },
                    { value: "numbers", label: "Numbers" }
                ]
                value: Config.bar.workspaceStyle
                onSelected: value => Config.bar.workspaceStyle = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Workspace count"
            description: "Number of workspace slots shown on the bar."

            SettingsSlider {
                minimum: 3
                maximum: 10
                step: 1
                decimals: 0
                value: Config.bar.workspaceCount
                sliderWidth: 200
                onMoved: value => Config.bar.workspaceCount = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Clock format"
            description: "24-hour, 12-hour, or time with the date beside it. Clicking the clock toggles the dashboard."

            Segmented {
                segmentWidth: 96
                options: [
                    { value: "24h", label: "24h" },
                    { value: "12h", label: "12h" },
                    { value: "with date", label: "With date" }
                ]
                value: Config.bar.clockFormat
                onSelected: value => Config.bar.clockFormat = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Show date"
            description: "Show a short date next to the clock in any format."

            M3Switch {
                checked: Config.bar.showDate
                onToggled: checked => Config.bar.showDate = checked
            }
        }
    }
}
