import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.editors

// Global-only VPN provider settings. Rows bind global Config directly and
// carry utilities.vpn.* scope paths so monitor scope locks them as global-only.
Card {
    id: root

    title: "VPN"
    subtitle: "VPN profiles and connection settings. VPN configuration is global and shared across all monitors."

    readonly property var providerOptions: {
        const options = [{ value: "", label: "None" }];
        const entries = Array.from(Config.utilities.vpn.providers ?? []);
        for (let i = 0; i < entries.length; i++) {
            const entry = entries[i];
            if (!entry || typeof entry !== "object")
                continue;
            const id = String(entry.id || entry.name || "").trim();
            if (id.length === 0)
                continue;
            const label = String(entry.displayName || entry.name || id);
            options.push({ value: id, label: label });
        }
        return options;
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.vpn.enabled"
        label: "Enable VPN"
        description: "Allow the VPN quick toggle and shell services to connect using the selected provider."

        M3Switch {
            checked: Config.utilities.vpn.enabled
            onToggled: checked => Config.utilities.vpn.enabled = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.vpn.selectedProvider"
        label: "Selected provider"
        description: "Provider profile used when connecting, chosen from the provider profiles configured below."

        SettingDropdown {
            implicitWidth: 220
            options: root.providerOptions
            current: Config.utilities.vpn.selectedProvider
            onSelected: value => Config.utilities.vpn.selectedProvider = value
        }
    }

    SettingRow {
        id: providersRow
        Layout.fillWidth: true
        scopePath: "utilities.vpn.providers"
        label: "Provider profiles"
        description: "Profiles consumed by the VPN service. Built-in names wireguard, warp, netbird and tailscale get default commands; custom profiles run the connect and disconnect commands below. Commands accept quoted arguments."
    }

    VpnProvidersEditor {
        Layout.fillWidth: true
        interactive: !providersRow.scopeBlocked
        value: Config.utilities.vpn.providers
        onEdited: list => Config.utilities.vpn.providers = list
    }
}
