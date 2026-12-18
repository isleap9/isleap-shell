import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsEditors.js" as Editors

// Editable list of VPN provider profile objects consumed by
// VpnProviders.resolveProvider. Emits `edited(list)` with fresh deep copies
// whenever a provider is added, changed or removed; `value` is never mutated.
// Unknown extra fields on existing provider entries are preserved.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var value: []
    property var rows: []
    property bool interactive: true

    signal edited(var list)

    implicitWidth: 480
    spacing: 8
    enabled: root.interactive
    opacity: root.interactive ? 1 : 0.45

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    component CaptionText: Text {
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
    }

    component FieldLabel: Text {
        Layout.preferredWidth: 132
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
    }

    component BodyText: Text {
        color: Colors.on_surface
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.secondary
        font.weight: root.screenTokens.fonts.weightMedium
    }

    function copyValue(value): var {
        if (value === undefined || value === null)
            return value;
        if (Array.isArray(value))
            return value.map(item => copyValue(item));
        if (typeof value === "object")
            return JSON.parse(JSON.stringify(value));
        return value;
    }

    function generateId(used): string {
        let base = "";
        if (typeof Vpn !== "undefined" && Vpn && typeof Vpn.generateId === "function")
            base = String(Vpn.generateId());
        if (base.length === 0)
            base = "vpn-" + Date.now().toString(36);
        const taken = used || {};
        let candidate = base;
        let suffix = 2;
        while (taken[candidate]) {
            candidate = base + "-" + suffix;
            suffix++;
        }
        return candidate;
    }

    function normalizeProvider(row): var {
        const source = row !== null && typeof row === "object" && !Array.isArray(row) ? row : {};
        const copy = {
            id: source.id === undefined || source.id === null ? "" : String(source.id).trim(),
            name: typeof source.name === "string" ? source.name : "",
            displayName: typeof source.displayName === "string" ? source.displayName : "",
            interface: typeof source.interface === "string" ? source.interface : "",
            connectCmd: Editors.asArray(source.connectCmd).map(token => String(token)),
            disconnectCmd: Editors.asArray(source.disconnectCmd).map(token => String(token))
        };
        for (const key of Object.keys(source)) {
            if (!(key in copy))
                copy[key] = copyValue(source[key]);
        }
        return copy;
    }

    function cloneRows(): var {
        return Editors.asArray(root.rows).map(row => copyValue(row));
    }

    function commit(): void {
        root.edited(cloneRows());
    }

    function syncFromValue(): void {
        const source = Editors.asArray(root.value);
        const taken = {};
        const next = source.map((row, index) => {
            const item = normalizeProvider(row);
            const previous = root.rows[index];
            if (item.id.length === 0 && previous && previous.id && !taken[String(previous.id)])
                item.id = String(previous.id);
            if (item.id.length === 0 || taken[item.id])
                item.id = root.generateId(taken);
            taken[item.id] = true;
            return item;
        });
        if (next.length === root.rows.length && JSON.stringify(next) === JSON.stringify(root.rows))
            return;
        root.rows = next;
    }

    function setField(index: int, field: string, text: string): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        root.rows[index][field] = text === undefined || text === null ? "" : String(text);
        root.commit();
    }

    function setCommand(index: int, field: string, text: string): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        root.rows[index][field] = Editors.parseCommandTokens(text);
        root.commit();
    }

    function addRow(): void {
        if (!root.interactive)
            return;
        const copy = cloneRows();
        const taken = {};
        for (let i = 0; i < copy.length; i++) {
            if (copy[i] && copy[i].id !== undefined && copy[i].id !== null)
                taken[String(copy[i].id)] = true;
        }
        copy.push({
            id: root.generateId(taken),
            name: "custom",
            displayName: "",
            interface: "",
            connectCmd: [],
            disconnectCmd: []
        });
        root.rows = copy;
        root.commit();
    }

    function removeRow(index: int): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        const copy = cloneRows();
        copy.splice(index, 1);
        root.rows = copy;
        root.commit();
    }

    Component.onCompleted: root.syncFromValue()
    onValueChanged: Qt.callLater(root.syncFromValue)

    Repeater {
        id: providersRepeater
        model: root.rows

        delegate: StyledRect {
            id: providerCard
            required property var modelData
            required property int index
            property string nameDraft: String(modelData.name || "")
            property string displayNameDraft: String(modelData.displayName || "")
            property string interfaceDraft: String(modelData.interface || "")
            property string connectDraft: Editors.formatCommandTokens(modelData.connectCmd)
            property string disconnectDraft: Editors.formatCommandTokens(modelData.disconnectCmd)

            Layout.fillWidth: true
            implicitHeight: providerLayout.implicitHeight + 24
            radius: 16
            color: Colors.surface_container_highest

            ColumnLayout {
                id: providerLayout
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        BodyText {
                            Layout.fillWidth: true
                            text: providerCard.displayNameDraft.length > 0
                                ? providerCard.displayNameDraft
                                : (providerCard.nameDraft.length > 0
                                    ? providerCard.nameDraft
                                    : String(providerCard.modelData.id || "Provider"))
                            elide: Text.ElideRight
                        }

                        CaptionText {
                            Layout.fillWidth: true
                            text: "ID: " + String(providerCard.modelData.id || "")
                            elide: Text.ElideRight
                        }
                    }

                    IconButton {
                        diameter: 32
                        iconSize: 18
                        icon: "delete"
                        background: Colors.surface_container_high
                        foreground: Colors.on_surface_variant
                        onClicked: root.removeRow(providerCard.index)
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 8

                    FieldLabel { text: "Name" }
                    SettingTextField {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 260
                        implicitHeight: 40
                        placeholderText: "custom"
                        text: providerCard.nameDraft
                        onEdited: value => { providerCard.nameDraft = value; root.setField(providerCard.index, "name", value); }
                    }

                    FieldLabel { text: "Display name" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "My VPN"
                        text: providerCard.displayNameDraft
                        onEdited: value => { providerCard.displayNameDraft = value; root.setField(providerCard.index, "displayName", value); }
                    }

                    FieldLabel { text: "Interface" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "wg0"
                        text: providerCard.interfaceDraft
                        onEdited: value => { providerCard.interfaceDraft = value; root.setField(providerCard.index, "interface", value); }
                    }

                    FieldLabel { text: "Connect command" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "pkexec wg-quick up wg0"
                        text: providerCard.connectDraft
                        onEdited: value => { providerCard.connectDraft = value; root.setCommand(providerCard.index, "connectCmd", value); }
                    }

                    FieldLabel { text: "Disconnect command" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "pkexec wg-quick down wg0"
                        text: providerCard.disconnectDraft
                        onEdited: value => { providerCard.disconnectDraft = value; root.setCommand(providerCard.index, "disconnectCmd", value); }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        PillButton {
            text: "Add provider"
            icon: "add"
            filled: true
            interactive: root.interactive
            onClicked: root.addRow()
        }
    }
}
