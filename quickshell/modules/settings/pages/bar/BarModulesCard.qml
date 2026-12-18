import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../../SettingsEditors.js" as Editors

// Bar module toggle and reorder list for the active scope. Helpers read
// cfg.bar.modules / cfg.bar.disabled through SettingsScope.config and always
// assign fresh arrays so sparse monitor overlays stay valid.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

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

    readonly property var moduleOrder: root.buildModuleOrder()

    function moduleList(value): var {
        return Editors.asArray(value).filter(name => typeof name === "string");
    }

    function buildModuleOrder(): var {
        const current = root.moduleList(cfg.bar.modules);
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
        if (root.moduleList(cfg.bar.disabled).includes(name))
            return false;
        if (root.moduleList(cfg.bar.modules).includes(name))
            return true;
        return name === "tray";
    }

    function setModuleEnabled(name: string, enabled: bool): void {
        const disabled = root.moduleList(cfg.bar.disabled);
        const nextDisabled = enabled
            ? disabled.filter(entry => entry !== name)
            : (disabled.includes(name) ? disabled : disabled.concat([name]));
        const disabledChanged = nextDisabled.length !== disabled.length
            || nextDisabled.some((entry, index) => entry !== disabled[index]);
        const current = root.moduleList(cfg.bar.modules);
        let nextModules = null;
        if (enabled && !current.includes(name)) {
            const orderIndex = root.knownModules.indexOf(name);
            if (orderIndex !== -1) {
                const insertAt = current.findIndex(existing => {
                    const index = root.knownModules.indexOf(existing);
                    return index > orderIndex;
                });
                nextModules = insertAt === -1
                    ? current.concat([name])
                    : current.slice(0, insertAt).concat([name], current.slice(insertAt));
            }
        }
        if (!disabledChanged && nextModules === null)
            return;
        Config.batchUpdate(() => {
            if (disabledChanged)
                cfg.bar.disabled = nextDisabled;
            if (nextModules !== null)
                cfg.bar.modules = nextModules;
        });
    }

    function moveModule(index: int, delta: int): void {
        const old = root.moduleList(cfg.bar.modules);
        const order = root.buildModuleOrder();
        const target = index + delta;
        if (target < 0 || target >= order.length)
            return;
        const next = order.slice();
        const item = next.splice(index, 1)[0];
        next.splice(target, 0, item);
        cfg.bar.modules = next.filter(name => old.includes(name) || root.isModuleEnabled(name));
    }

    title: "Modules"
    subtitle: "Toggle modules and change their order. Changes appear on the bar immediately. The compact resource rings module is configured under Dashboard → Compact bar resources module."

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 10

        ScopeOverrideBadge {
            Layout.fillWidth: true
            scopePath: "bar.disabled"
        }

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
                scopePath: "bar.modules"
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
