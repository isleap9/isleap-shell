import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsEditors.js" as Editors

// Editable key/value rows for the utilities.gameMode.options map. Keys are
// trimmed Hyprland option paths; values parse through parseOptionValue.
// Blank-key drafts stay local until named, duplicate renames are ignored and
// `edited(map)` always emits a fresh object; `value` is never mutated.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var value: ({})
    property var rows: []
    property bool interactive: true

    signal edited(var map)

    readonly property var addDefaults: ({ key: "", value: "0" })

    implicitWidth: 480
    spacing: 8
    enabled: root.interactive
    opacity: root.interactive ? 1 : 0.45

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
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

    function optionText(value): string {
        if (typeof value === "boolean")
            return value ? "true" : "false";
        if (value === undefined || value === null)
            return "";
        return String(value);
    }

    function rowsFromValue(value): var {
        const out = [];
        if (value !== null && typeof value === "object" && !Array.isArray(value)) {
            for (const key of Object.keys(value))
                out.push({ key: String(key), value: root.optionText(value[key]) });
        }
        return out;
    }

    function cloneRows(): var {
        return Editors.asArray(root.rows).map(row => copyValue(row));
    }

    function hasCommittedKey(row): bool {
        const raw = row && row.key !== undefined && row.key !== null ? String(row.key) : "";
        return raw.trim().length > 0;
    }

    function buildMap(source): var {
        const rows = source === undefined ? root.rows : Editors.asArray(source);
        const map = {};
        for (let i = 0; i < rows.length; i++) {
            const row = rows[i] || {};
            const key = String(row.key === undefined || row.key === null ? "" : row.key).trim();
            if (key.length === 0)
                continue;
            map[key] = Editors.parseOptionValue(row.value);
        }
        return map;
    }

    function commit(): void {
        root.edited(root.buildMap());
    }

    function syncFromValue(): void {
        const hasEntries = root.value !== null && typeof root.value === "object"
            && !Array.isArray(root.value) && Object.keys(root.value).length > 0;
        if (!hasEntries && root.rows.length === 0)
            return;
        const next = root.rowsFromValue(root.value);
        if (JSON.stringify(root.buildMap(next)) === JSON.stringify(root.buildMap(root.rows)))
            return;
        root.rows = next;
    }

    function isDuplicateKey(index: int, key: string): bool {
        const trimmed = String(key === undefined || key === null ? "" : key).trim();
        if (trimmed.length === 0)
            return false;
        for (let i = 0; i < root.rows.length; i++) {
            if (i === index)
                continue;
            if (String(root.rows[i].key === undefined || root.rows[i].key === null ? "" : root.rows[i].key).trim() === trimmed)
                return true;
        }
        return false;
    }

    function setKey(index: int, text: string): bool {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return false;
        const trimmed = String(text === undefined || text === null ? "" : text).trim();
        if (root.isDuplicateKey(index, trimmed))
            return false;
        const previous = String(root.rows[index].key === undefined || root.rows[index].key === null ? "" : root.rows[index].key).trim();
        root.rows[index].key = trimmed;
        if (trimmed !== previous && (previous.length > 0 || trimmed.length > 0))
            root.commit();
        return true;
    }

    function setValue(index: int, text: string): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        root.rows[index].value = text === undefined || text === null ? "" : String(text);
        if (root.hasCommittedKey(root.rows[index]))
            root.commit();
    }

    function addRow(): void {
        if (!root.interactive)
            return;
        const copy = cloneRows();
        copy.push(root.copyValue(root.addDefaults));
        root.rows = copy;
    }

    function removeRow(index: int): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        const copy = cloneRows();
        const removed = copy[index];
        copy.splice(index, 1);
        root.rows = copy;
        if (root.hasCommittedKey(removed))
            root.commit();
    }

    Component.onCompleted: root.syncFromValue()
    onValueChanged: Qt.callLater(root.syncFromValue)

    Repeater {
        id: optionsRepeater
        model: root.rows

        delegate: StyledRect {
            id: optionCard
            required property var modelData
            required property int index
            property string keyDraft: String(modelData.key || "")
            property string valueDraft: root.optionText(modelData.value)

            Layout.fillWidth: true
            implicitHeight: 64
            radius: 16
            color: Colors.surface_container_highest

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                SettingTextField {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    implicitHeight: 40
                    placeholderText: "option:path"
                    text: optionCard.keyDraft
                    onEdited: value => {
                        if (root.setKey(optionCard.index, value))
                            optionCard.keyDraft = value;
                        else
                            optionCard.keyDraft = String(optionCard.modelData.key || "");
                    }
                }

                SettingTextField {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    implicitHeight: 40
                    placeholderText: "0, true or text"
                    text: optionCard.valueDraft
                    onEdited: value => {
                        optionCard.valueDraft = value;
                        root.setValue(optionCard.index, value);
                    }
                }

                IconButton {
                    diameter: 32
                    iconSize: 18
                    icon: "delete"
                    background: Colors.surface_container_high
                    foreground: Colors.on_surface_variant
                    onClicked: root.removeRow(optionCard.index)
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        PillButton {
            text: "Add option"
            icon: "add"
            filled: true
            interactive: root.interactive
            onClicked: root.addRow()
        }
    }
}
