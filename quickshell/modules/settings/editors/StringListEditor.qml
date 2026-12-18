import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsEditors.js" as Editors

// Editable list of strings. Emits `edited(list)` with a fresh array whenever an
// entry is added, edited or removed; the input `value` is never mutated.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var value: []
    property string placeholder: "Add value"
    property string addLabel: "Add"
    property bool interactive: true
    property string label: ""

    signal edited(var list)

    property var entries: []
    property string addDraft: ""

    implicitWidth: 320
    spacing: 8
    enabled: root.interactive
    opacity: root.interactive ? 1 : 0.45

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    function syncFromValue(): void {
        const next = Editors.asArray(root.value);
        if (next.length === root.entries.length && next.every((item, index) => String(item) === String(root.entries[index])))
            return;
        root.entries = next;
    }

    function update(index: int, text: string): void {
        if (!root.interactive || index < 0 || index >= root.entries.length)
            return;
        const trimmed = String(text === undefined || text === null ? "" : text).trim();
        if (trimmed.length === 0)
            return;
        if (trimmed === String(root.entries[index]))
            return;
        const copy = Editors.asArray(root.entries);
        copy[index] = trimmed;
        root.entries = copy;
        root.edited(copy.slice());
    }

    function remove(index: int): void {
        if (!root.interactive || index < 0 || index >= root.entries.length)
            return;
        const copy = Editors.asArray(root.entries);
        copy.splice(index, 1);
        root.entries = copy;
        root.edited(copy.slice());
    }

    function add(text: string): void {
        if (!root.interactive)
            return;
        const trimmed = String(text === undefined || text === null ? "" : text).trim();
        if (trimmed.length === 0)
            return;
        const copy = Editors.asArray(root.entries);
        copy.push(trimmed);
        root.entries = copy;
        root.addDraft = "";
        root.edited(copy.slice());
    }

    Component.onCompleted: root.syncFromValue()
    onValueChanged: Qt.callLater(root.syncFromValue)

    Text {
        visible: root.label.length > 0
        Layout.fillWidth: true
        text: root.label
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.caption
        font.weight: screenTokens.fonts.weightMedium
    }

    Repeater {
        id: entryRepeater
        model: root.entries

        delegate: RowLayout {
            id: entryRow
            required property var modelData
            required property int index
            property string draft: String(modelData)

            Layout.fillWidth: true
            Layout.preferredHeight: 40
            spacing: 8

            SettingTextField {
                id: entryField
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                implicitHeight: 40
                enabled: root.interactive
                text: entryRow.draft
                onEdited: value => entryRow.draft = value
                onAccepted: root.update(entryRow.index, entryRow.draft)
                onEditingFinished: {
                    root.update(entryRow.index, entryRow.draft);
                    if (String(entryRow.draft).trim().length === 0)
                        entryRow.draft = String(entryRow.modelData);
                }
            }

            IconButton {
                Layout.alignment: Qt.AlignVCenter
                diameter: 32
                iconSize: 18
                icon: "close"
                enabled: root.interactive
                onClicked: root.remove(entryRow.index)
            }
        }
    }

    RowLayout {
        id: addRow
        Layout.fillWidth: true
        Layout.preferredHeight: 40
        spacing: 8

        SettingTextField {
            id: addField
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            implicitHeight: 40
            enabled: root.interactive
            placeholderText: root.placeholder
            text: root.addDraft
            onEdited: value => root.addDraft = value
            onAccepted: root.add(root.addDraft)
        }

        PillButton {
            id: addButton
            Layout.alignment: Qt.AlignVCenter
            text: root.addLabel
            icon: "add"
            filled: true
            interactive: root.interactive
            onClicked: root.add(root.addDraft)
        }
    }
}
