import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Bar settings: edge and sizes, behaviour, modules, workspaces, active
// window, tray, clock, status icons and bar scroll actions.
ColumnLayout {
    id: root

    spacing: 16

    readonly property var knownModules: [
        "logo", "launcher", "workspaces", "activeWindow", "spacer", "tray", "status", "clock", "power"
    ]

    readonly property var moduleMeta: ({
        logo: { label: "Logo", icon: "auto_awesome", description: "Distro or configured logo toggling the launcher." },
        launcher: { label: "Launcher", icon: "apps", description: "Open the launcher drawer." },
        workspaces: { label: "Workspaces", icon: "workspaces", description: "Workspace switcher capsule." },
        activeWindow: { label: "Active window", icon: "web_asset", description: "Focused app icon and title." },
        spacer: { label: "Spacer", icon: "space_bar", description: "Expands to push the modules apart." },
        tray: { label: "System tray", icon: "widgets", description: "Status icons from tray applications." },
        status: { label: "Status", icon: "wifi", description: "Wi-Fi, Bluetooth, audio, battery and optional status icons." },
        clock: { label: "Clock", icon: "schedule", description: "Time, date, icon and optional seconds." },
        power: { label: "Power", icon: "power_settings_new", description: "Opens the session actions." }
    })

    readonly property var knownStatusIcons: [
        "lockStatus", "kbLayout", "network", "bluetooth", "audio", "microphone", "battery"
    ]

    readonly property var statusMeta: ({
        lockStatus: { label: "Lock keys", icon: "keyboard_capslock", description: "Caps Lock and Num Lock badges, shown while a lock is active." },
        kbLayout: { label: "Keyboard layout", icon: "keyboard", description: "Active Hyprland keyboard layout code." },
        network: { label: "Network", icon: "wifi", description: "Wi-Fi or wired connection state; opens the network popup." },
        bluetooth: { label: "Bluetooth", icon: "bluetooth", description: "Bluetooth adapter state; opens the Bluetooth popup." },
        audio: { label: "Speakers", icon: "volume_up", description: "Output volume and mute state; opens the audio popup." },
        microphone: { label: "Microphone", icon: "mic", description: "Default input mute state; opens the audio popup." },
        battery: { label: "Battery", icon: "battery_full", description: "Battery level and charging state (when Services → Battery is on)." }
    })

    readonly property var moduleOrder: root.buildModuleOrder()
    readonly property var statusOrder: root.buildStatusOrder()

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
        if ((Config.bar.disabled ?? []).includes(name))
            return false;
        if ((Config.bar.modules ?? []).includes(name))
            return true;
        return name === "tray";
    }

    function setModuleEnabled(name: string, enabled: bool): void {
        const disabled = (Config.bar.disabled ?? []).slice();
        const index = disabled.indexOf(name);
        if (!enabled && index === -1)
            disabled.push(name);
        else if (enabled && index !== -1)
            disabled.splice(index, 1);
        Config.bar.disabled = disabled;
        if (enabled) {
            const current = (Config.bar.modules ?? []).slice();
            if (!current.includes(name)) {
                const order = root.knownModules;
                const orderIndex = order.indexOf(name);
                if (orderIndex !== -1) {
                    const insertAt = current.findIndex(existing => order.indexOf(existing) > orderIndex && order.indexOf(existing) !== -1);
                    if (insertAt === -1)
                        current.push(name);
                    else
                        current.splice(insertAt, 0, name);
                    Config.bar.modules = current;
                }
            }
        }
    }

    function moveModule(index: int, delta: int): void {
        const old = Config.bar.modules ?? [];
        const order = root.buildModuleOrder();
        const target = index + delta;
        if (target < 0 || target >= order.length)
            return;
        const next = order.slice();
        const item = next.splice(index, 1)[0];
        next.splice(target, 0, item);
        Config.bar.modules = next.filter(name => old.includes(name) || root.isModuleEnabled(name));
    }

    function buildStatusOrder(): var {
        const current = Config.bar.statusIcons ?? [];
        const result = [];
        for (const name of current) {
            if (root.knownStatusIcons.includes(name) && !result.includes(name))
                result.push(name);
        }
        for (const name of root.knownStatusIcons) {
            if (!result.includes(name))
                result.push(name);
        }
        return result;
    }

    function isStatusEnabled(name: string): bool {
        return !(Config.bar.statusDisabled ?? []).includes(name);
    }

    function setStatusEnabled(name: string, enabled: bool): void {
        const disabled = (Config.bar.statusDisabled ?? []).slice();
        const index = disabled.indexOf(name);
        if (!enabled && index === -1)
            disabled.push(name);
        else if (enabled && index !== -1)
            disabled.splice(index, 1);
        Config.bar.statusDisabled = disabled;
    }

    function moveStatusIcon(index: int, delta: int): void {
        const order = root.buildStatusOrder();
        const target = index + delta;
        if (target < 0 || target >= order.length)
            return;
        const next = order.slice();
        const item = next.splice(index, 1)[0];
        next.splice(target, 0, item);
        Config.bar.statusIcons = next;
    }

    function resetPage(): void {
        const defaults = Defaults.bar;
        Config.bar.edge = defaults.edge;
        Config.bar.thickness = defaults.thickness;
        Config.bar.autoHide = defaults.autoHide;
        Config.bar.showOnHover = defaults.showOnHover;
        Config.bar.dragThreshold = defaults.dragThreshold;
        Config.bar.modules = defaults.modules.slice();
        Config.bar.disabled = defaults.disabled.slice();
        Config.bar.workspaceStyle = defaults.workspaceStyle;
        Config.bar.workspaceCount = defaults.workspaceCount;
        Config.bar.clockFormat = defaults.clockFormat;
        Config.bar.showDate = defaults.showDate;
        Config.bar.workspaces.activeIndicator = defaults.workspaces.activeIndicator;
        Config.bar.workspaces.activeTrail = defaults.workspaces.activeTrail;
        Config.bar.workspaces.occupiedBg = defaults.workspaces.occupiedBg;
        Config.bar.workspaces.showUnoccupied = defaults.workspaces.showUnoccupied;
        Config.bar.workspaces.perMonitor = defaults.workspaces.perMonitor;
        Config.bar.workspaces.showWindows = defaults.workspaces.showWindows;
        Config.bar.workspaces.maxWindowIcons = defaults.workspaces.maxWindowIcons;
        Config.bar.activeWindow.showTitle = defaults.activeWindow.showTitle;
        Config.bar.activeWindow.showOnHover = defaults.activeWindow.showOnHover;
        Config.bar.activeWindow.compact = defaults.activeWindow.compact;
        Config.bar.activeWindow.inverted = defaults.activeWindow.inverted;
        Config.bar.tray.background = defaults.tray.background;
        Config.bar.tray.recolour = defaults.tray.recolour;
        Config.bar.tray.compact = defaults.tray.compact;
        Config.bar.clock.background = defaults.clock.background;
        Config.bar.clock.showIcon = defaults.clock.showIcon;
        Config.bar.clock.showSeconds = defaults.clock.showSeconds;
        Config.bar.statusIcons = defaults.statusIcons.slice();
        Config.bar.statusDisabled = defaults.statusDisabled.slice();
        Config.bar.scrollActions.workspaces = defaults.scrollActions.workspaces;
        Config.bar.scrollActions.volume = defaults.scrollActions.volume;
        Config.bar.scrollActions.brightness = defaults.scrollActions.brightness;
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
    }

    Card {
        Layout.fillWidth: true
        title: "Behaviour"
        subtitle: "Persistent bars stay visible at all times. Auto-hidden bars reveal on hover, or on a drag away from the edge when show on hover is off. Per-monitor visibility lives in Monitors → Monitor bar visibility."

        SettingRow {
            Layout.fillWidth: true
            label: "Persistent"
            description: "Keep the bar visible at all times."

            M3Switch {
                checked: !Config.bar.autoHide
                onToggled: checked => Config.bar.autoHide = !checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            enabled: Config.bar.autoHide
            label: "Show on hover"
            description: "Reveal the auto-hidden bar when the pointer touches its edge."

            M3Switch {
                checked: Config.bar.showOnHover
                onToggled: checked => Config.bar.showOnHover = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            enabled: Config.bar.autoHide
            label: "Drag threshold"
            description: "Pixels dragged away from the edge before the bar reveals (when show on hover is off)."

            SettingsSlider {
                minimum: 0
                maximum: 100
                step: 5
                decimals: 0
                suffix: " px"
                value: Config.bar.dragThreshold
                sliderWidth: 200
                onMoved: value => Config.bar.dragThreshold = Math.round(value)
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Modules"
        subtitle: "Toggle modules and change their order. Changes appear on the bar immediately. The compact resource rings module is configured under Dashboard → Compact bar resources module."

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
        title: "Workspaces"
        subtitle: "Workspace capsule style, count and per-workspace indicators."

        SettingRow {
            Layout.fillWidth: true
            label: "Workspace style"
            description: "Indicator style inside the workspace capsule."

            Segmented {
                options: [
                    { value: "shapes", label: "Shapes" },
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
            label: "Active indicator"
            description: "Moving highlight on the focused workspace."

            M3Switch {
                checked: Config.bar.workspaces.activeIndicator
                onToggled: checked => Config.bar.workspaces.activeIndicator = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Active trail"
            description: "Let a fading highlight trail behind the active indicator while it moves."

            M3Switch {
                checked: Config.bar.workspaces.activeTrail
                onToggled: checked => Config.bar.workspaces.activeTrail = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Occupied background"
            description: "Draw a subtle rounded background behind workspaces that have windows."

            M3Switch {
                checked: Config.bar.workspaces.occupiedBg
                onToggled: checked => Config.bar.workspaces.occupiedBg = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Show unoccupied"
            description: "Show empty workspace slots instead of only active and occupied workspaces."

            M3Switch {
                checked: Config.bar.workspaces.showUnoccupied
                onToggled: checked => Config.bar.workspaces.showUnoccupied = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Per monitor"
            description: "Only count workspace windows and occupancy on the monitor that hosts this bar."

            M3Switch {
                checked: Config.bar.workspaces.perMonitor
                onToggled: checked => Config.bar.workspaces.perMonitor = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Show windows"
            description: "Show app icons of open windows on each workspace."

            M3Switch {
                checked: Config.bar.workspaces.showWindows
                onToggled: checked => Config.bar.workspaces.showWindows = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            enabled: Config.bar.workspaces.showWindows
            label: "Max window icons"
            description: "Maximum app icons shown per workspace (0 hides them)."

            SettingsSlider {
                minimum: 0
                maximum: 5
                step: 1
                decimals: 0
                value: Config.bar.workspaces.maxWindowIcons
                sliderWidth: 200
                onMoved: value => Config.bar.workspaces.maxWindowIcons = Math.round(value)
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Active window"
        subtitle: "The focused app icon and its window title."

        SettingRow {
            Layout.fillWidth: true
            label: "Show title"
            description: "Show the focused window title beside (or rotated along) the app icon."

            M3Switch {
                checked: Config.bar.activeWindow.showTitle
                onToggled: checked => Config.bar.activeWindow.showTitle = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            enabled: Config.bar.activeWindow.showTitle
            label: "Show on hover"
            description: "Only expand the title while the pointer is over the active window module."

            M3Switch {
                checked: Config.bar.activeWindow.showOnHover
                onToggled: checked => Config.bar.activeWindow.showOnHover = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            enabled: Config.bar.activeWindow.showTitle
            label: "Compact"
            description: "Shorten titles like “App — Document” to the part after the separator."

            M3Switch {
                checked: Config.bar.activeWindow.compact
                onToggled: checked => Config.bar.activeWindow.compact = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            enabled: Config.bar.activeWindow.showTitle
            label: "Inverted"
            description: "Swap the title and icon order (horizontal) or rotate the title the other way (vertical)."

            M3Switch {
                checked: Config.bar.activeWindow.inverted
                onToggled: checked => Config.bar.activeWindow.inverted = checked
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Tray"
        subtitle: "System tray icons from StatusNotifierItem applications."

        SettingRow {
            Layout.fillWidth: true
            label: "Background"
            description: "Draw a rounded capsule behind the tray icons."

            M3Switch {
                checked: Config.bar.tray.background
                onToggled: checked => Config.bar.tray.background = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Recolour icons"
            description: "Tint tray icons with the theme primary colour."

            M3Switch {
                checked: Config.bar.tray.recolour
                onToggled: checked => Config.bar.tray.recolour = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Compact"
            description: "Collapse the tray into an expand button that opens the icons on hover."

            M3Switch {
                checked: Config.bar.tray.compact
                onToggled: checked => Config.bar.tray.compact = checked
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Clock"
        subtitle: "Clock format, date, seconds, icon and background."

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

        SettingRow {
            Layout.fillWidth: true
            label: "Show seconds"
            description: "Add a seconds readout and update the clock every second."

            M3Switch {
                checked: Config.bar.clock.showSeconds
                onToggled: checked => Config.bar.clock.showSeconds = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Show icon"
            description: "Show a calendar icon above or beside the time."

            M3Switch {
                checked: Config.bar.clock.showIcon
                onToggled: checked => Config.bar.clock.showIcon = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Background"
            description: "Draw a rounded pill background behind the clock."

            M3Switch {
                checked: Config.bar.clock.background
                onToggled: checked => Config.bar.clock.background = checked
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Status icons"
        subtitle: "Choose which indicators appear in the status capsule and in what order. Lock keys and keyboard layout only appear when available."

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            Repeater {
                model: root.statusOrder

                delegate: SettingRow {
                    id: statusRow

                    required property string modelData
                    required property int index
                    readonly property var meta: root.statusMeta[statusRow.modelData] || {
                        label: statusRow.modelData,
                        icon: "extension",
                        description: ""
                    }

                    Layout.fillWidth: true
                    label: statusRow.meta.label
                    description: statusRow.meta.description
                    icon: statusRow.meta.icon

                    IconButton {
                        diameter: 32
                        iconSize: 18
                        icon: "arrow_upward"
                        background: Colors.surface_container_highest
                        foreground: Colors.on_surface_variant
                        enabled: statusRow.index > 0
                        onClicked: root.moveStatusIcon(statusRow.index, -1)
                    }

                    IconButton {
                        diameter: 32
                        iconSize: 18
                        icon: "arrow_downward"
                        background: Colors.surface_container_highest
                        foreground: Colors.on_surface_variant
                        enabled: statusRow.index < root.statusOrder.length - 1
                        onClicked: root.moveStatusIcon(statusRow.index, 1)
                    }

                    M3Switch {
                        checked: root.isStatusEnabled(statusRow.modelData)
                        onToggled: checked => root.setStatusEnabled(statusRow.modelData, checked)
                    }
                }
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Scroll actions"
        subtitle: "Wheel actions over the bar strip. The first half along the bar adjusts volume, the second half adjusts brightness."

        SettingRow {
            Layout.fillWidth: true
            label: "Workspaces"
            description: "Scroll over the workspace capsule to switch to the next or previous workspace."

            M3Switch {
                checked: Config.bar.scrollActions.workspaces
                onToggled: checked => Config.bar.scrollActions.workspaces = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Volume"
            description: "Scroll on the first half of the bar to raise or lower the output volume."

            M3Switch {
                checked: Config.bar.scrollActions.volume
                onToggled: checked => Config.bar.scrollActions.volume = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Brightness"
            description: "Scroll on the second half of the bar to raise or lower screen brightness."

            M3Switch {
                checked: Config.bar.scrollActions.brightness
                onToggled: checked => Config.bar.scrollActions.brightness = checked
            }
        }
    }
}
