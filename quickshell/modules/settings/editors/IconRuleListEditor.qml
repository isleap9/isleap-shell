import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsEditors.js" as Editors

// Editable list of icon rule objects consumed by IconRules.matchIconRule
// (name / regex / flags / icon). Emits `edited(list)` with fresh deep copies
// whenever a rule is added, changed or removed; `value` is never mutated.
// Entries stay partial until explicitly removed and unknown extra fields on
// existing rule entries are preserved.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var value: []
    property var rows: []
    property bool interactive: true

    signal edited(var list)

    readonly property var addDefaults: ({
        name: "",
        regex: "",
        flags: "",
        icon: "image"
    })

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
        Layout.preferredWidth: 110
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

    function normalizeRow(row): var {
        const source = row !== null && typeof row === "object" && !Array.isArray(row) ? row : {};
        const rule = {
            name: source.name === undefined || source.name === null ? "" : String(source.name),
            regex: source.regex === undefined || source.regex === null ? "" : String(source.regex),
            flags: source.flags === undefined || source.flags === null ? "" : String(source.flags),
            icon: source.icon === undefined || source.icon === null ? "" : String(source.icon)
        };
        const known = ["name", "regex", "flags", "icon"];
        for (const key of Object.keys(source)) {
            if (known.indexOf(key) === -1)
                rule[key] = copyValue(source[key]);
        }
        return rule;
    }

    function cloneRows(): var {
        return Editors.asArray(root.rows).map(row => copyValue(row));
    }

    function commit(): void {
        root.edited(cloneRows());
    }

    function syncFromValue(): void {
        const next = Editors.asArray(root.value).map(row => normalizeRow(row));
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

    function addRow(): void {
        if (!root.interactive)
            return;
        const copy = cloneRows();
        copy.push(normalizeRow(root.addDefaults));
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

    Text {
        Layout.fillWidth: true
        visible: root.rows.length === 0
        text: "No icon rules yet. Add a rule to match names or regex patterns to an icon."
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
        wrapMode: Text.WordWrap
    }

    Repeater {
        id: rulesRepeater
        model: root.rows

        delegate: StyledRect {
            id: ruleCard
            required property var modelData
            required property int index
            property string nameDraft: String(modelData.name ?? "")
            property string regexDraft: String(modelData.regex ?? "")
            property string flagsDraft: String(modelData.flags ?? "")
            property string iconDraft: String(modelData.icon ?? "")

            Layout.fillWidth: true
            implicitHeight: ruleLayout.implicitHeight + 24
            radius: 16
            color: Colors.surface_container_highest

            ColumnLayout {
                id: ruleLayout
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    BodyText {
                        Layout.fillWidth: true
                        text: "Rule " + (ruleCard.index + 1)
                        elide: Text.ElideRight
                    }

                    CaptionText {
                        text: "Icon required"
                    }

                    IconButton {
                        diameter: 32
                        iconSize: 18
                        icon: "delete"
                        background: Colors.surface_container_high
                        foreground: Colors.on_surface_variant
                        onClicked: root.removeRow(ruleCard.index)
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
                        implicitHeight: 40
                        placeholderText: "Exact name to match"
                        text: ruleCard.nameDraft
                        onEdited: value => { ruleCard.nameDraft = value; root.setField(ruleCard.index, "name", value); }
                    }

                    FieldLabel { text: "Regex" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "Pattern (optional)"
                        text: ruleCard.regexDraft
                        onEdited: value => { ruleCard.regexDraft = value; root.setField(ruleCard.index, "regex", value); }
                    }

                    FieldLabel { text: "Flags" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "Regex flags, e.g. i"
                        text: ruleCard.flagsDraft
                        onEdited: value => { ruleCard.flagsDraft = value; root.setField(ruleCard.index, "flags", value); }
                    }

                    FieldLabel { text: "Icon" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "Material Symbols icon name"
                        text: ruleCard.iconDraft
                        onEdited: value => { ruleCard.iconDraft = value; root.setField(ruleCard.index, "icon", value); }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        PillButton {
            text: "Add rule"
            icon: "add"
            filled: true
            interactive: root.interactive
            onClicked: root.addRow()
        }
    }
}
