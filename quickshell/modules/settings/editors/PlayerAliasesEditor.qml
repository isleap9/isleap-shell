import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsEditors.js" as Editors

// Editable list of MPRIS player aliases. Emits `edited(list)` with fresh deep
// copies whenever an alias is added, changed or removed; `value` is never
// mutated. Empty/partial rows are kept until explicitly removed.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var value: []
    property var rows: []
    property bool interactive: true

    signal edited(var list)

    readonly property var addDefaults: ({ from: "", to: "" })

    implicitWidth: 440
    spacing: 8
    enabled: root.interactive
    opacity: root.interactive ? 1 : 0.45

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    function cloneRows(): var {
        return Editors.normalizePlayerAliases(root.rows);
    }

    function commit(): void {
        root.edited(Editors.normalizePlayerAliases(root.rows));
    }

    function syncFromValue(): void {
        const next = Editors.normalizePlayerAliases(Editors.asArray(root.value));
        if (next.length === root.rows.length && JSON.stringify(next) === JSON.stringify(root.rows))
            return;
        root.rows = next;
    }

    function setField(index: int, field: string, text: string): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        if (field !== "from" && field !== "to")
            return;
        const next = text === undefined || text === null ? "" : String(text);
        root.rows[index][field] = next;
        root.commit();
    }

    function addRow(): void {
        if (!root.interactive)
            return;
        const copy = cloneRows();
        copy.push(Editors.normalizePlayerAliases([root.addDefaults])[0]);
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
        text: "No player aliases yet. Add one to rename an MPRIS player identity."
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
        wrapMode: Text.WordWrap
    }

    Repeater {
        id: aliasRepeater
        model: root.rows

        delegate: RowLayout {
            id: aliasRow
            required property var modelData
            required property int index
            property string fromDraft: String(modelData.from ?? "")
            property string toDraft: String(modelData.to ?? "")

            Layout.fillWidth: true
            spacing: 8

            SettingTextField {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                implicitHeight: 40
                enabled: root.interactive
                placeholderText: "MPRIS identity (from)"
                text: aliasRow.fromDraft
                onEdited: value => { aliasRow.fromDraft = value; root.setField(aliasRow.index, "from", value); }
            }

            SettingTextField {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                implicitHeight: 40
                enabled: root.interactive
                placeholderText: "Display name (to)"
                text: aliasRow.toDraft
                onEdited: value => { aliasRow.toDraft = value; root.setField(aliasRow.index, "to", value); }
            }

            IconButton {
                Layout.alignment: Qt.AlignVCenter
                diameter: 32
                iconSize: 18
                icon: "close"
                enabled: root.interactive
                onClicked: root.removeRow(aliasRow.index)
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        PillButton {
            text: "Add alias"
            icon: "add"
            filled: true
            interactive: root.interactive
            onClicked: root.addRow()
        }
    }
}
