import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../../SettingsEditors.js" as Editors

// Status capsule icon order and visibility for the active scope. Helpers read
// cfg.bar.statusIcons / cfg.bar.statusDisabled through SettingsScope.config
// and always assign fresh arrays for sparse monitor overlays.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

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

    readonly property var statusOrder: root.buildStatusOrder()

    function statusList(value): var {
        return Editors.asArray(value).filter(name => typeof name === "string");
    }

    function buildStatusOrder(): var {
        const current = root.statusList(cfg.bar.statusIcons);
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
        return !root.statusList(cfg.bar.statusDisabled).includes(name);
    }

    function setStatusEnabled(name: string, enabled: bool): void {
        const disabled = root.statusList(cfg.bar.statusDisabled);
        const nextDisabled = enabled
            ? disabled.filter(entry => entry !== name)
            : (disabled.includes(name) ? disabled : disabled.concat([name]));
        const changed = nextDisabled.length !== disabled.length
            || nextDisabled.some((entry, index) => entry !== disabled[index]);
        if (!changed)
            return;
        cfg.bar.statusDisabled = nextDisabled;
    }

    function moveStatusIcon(index: int, delta: int): void {
        const order = root.buildStatusOrder();
        const target = index + delta;
        if (target < 0 || target >= order.length)
            return;
        const next = order.slice();
        const item = next.splice(index, 1)[0];
        next.splice(target, 0, item);
        cfg.bar.statusIcons = next;
    }

    title: "Status icons"
    subtitle: "Choose which indicators appear in the status capsule and in what order. Lock keys and keyboard layout only appear when available."

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 10

        ScopeOverrideBadge {
            Layout.fillWidth: true
            scopePath: "bar.statusDisabled"
        }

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
                scopePath: "bar.statusIcons"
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
