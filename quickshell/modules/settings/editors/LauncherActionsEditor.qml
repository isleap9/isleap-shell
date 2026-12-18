import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsEditors.js" as Editors

// Editable list of custom launcher action objects. Emits `edited(list)` with
// fresh deep copies whenever an action is added, changed or removed; `value`
// is never mutated. Autocomplete and Set mode dropdowns derive from and write
// command tokens (["autocomplete", mode] / ["setMode", mode]); legacy separate
// action fields are dropped.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var value: []
    property var rows: []
    property bool interactive: true

    signal edited(var list)

    readonly property var addDefaults: ({
        name: "Custom action",
        icon: "bolt",
        description: "",
        command: [],
        enabled: true,
        dangerous: false
    })

    readonly property var autocompleteOptions: [
        { value: "", label: "None" },
        { value: "calc", label: "Calculator" },
        { value: "scheme", label: "Scheme" },
        { value: "variant", label: "Variant" },
        { value: "wallpaper", label: "Wallpaper" }
    ]

    readonly property var setModeOptions: [
        { value: "", label: "None" },
        { value: "light", label: "Light" },
        { value: "dark", label: "Dark" }
    ]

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

    function cloneRows(): var {
        return Editors.normalizeLauncherActions(root.rows);
    }

    function commit(): void {
        root.edited(Editors.normalizeLauncherActions(root.rows));
    }

    function syncFromValue(): void {
        const next = Editors.normalizeLauncherActions(Editors.asArray(root.value));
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

    function setCommand(index: int, text: string): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        const copy = cloneRows();
        copy[index].command = Editors.parseCommandTokens(text === undefined || text === null ? "" : String(text));
        root.rows = Editors.normalizeLauncherActions(copy);
        root.commit();
    }

    function setCommandTokens(index: int, tokens): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        const copy = cloneRows();
        copy[index].command = Editors.asArray(tokens).map(token => String(token));
        root.rows = Editors.normalizeLauncherActions(copy);
        root.commit();
    }

    function setBoolean(index: int, field: string, checked: bool): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        const copy = cloneRows();
        copy[index][field] = checked === true;
        root.rows = Editors.normalizeLauncherActions(copy);
        root.commit();
    }

    function addRow(): void {
        if (!root.interactive)
            return;
        const copy = cloneRows();
        copy.push(Editors.normalizeLauncherActions([root.addDefaults])[0]);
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
        text: "No custom actions yet. Add one to replace the built-in default actions."
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
        wrapMode: Text.WordWrap
    }

    Repeater {
        id: actionsRepeater
        model: root.rows

        delegate: StyledRect {
            id: actionCard
            required property var modelData
            required property int index
            property string nameDraft: String(modelData.name ?? "")
            property string iconDraft: String(modelData.icon ?? "")
            property string descriptionDraft: String(modelData.description ?? "")
            property string commandDraft: Editors.formatCommandTokens(modelData.command)

            Layout.fillWidth: true
            implicitHeight: actionLayout.implicitHeight + 24
            radius: 16
            color: Colors.surface_container_highest

            ColumnLayout {
                id: actionLayout
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    BodyText {
                        Layout.fillWidth: true
                        text: "Action " + (actionCard.index + 1)
                        elide: Text.ElideRight
                    }

                    CaptionText { text: "Enabled" }
                    M3Switch { checked: actionCard.modelData.enabled !== false; onToggled: checked => root.setBoolean(actionCard.index, "enabled", checked) }

                    CaptionText { text: "Dangerous" }
                    M3Switch { checked: actionCard.modelData.dangerous === true; onToggled: checked => root.setBoolean(actionCard.index, "dangerous", checked) }

                    IconButton {
                        diameter: 32
                        iconSize: 18
                        icon: "delete"
                        background: Colors.surface_container_high
                        foreground: Colors.on_surface_variant
                        onClicked: root.removeRow(actionCard.index)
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
                        placeholderText: "Custom action"
                        text: actionCard.nameDraft
                        onEdited: value => { actionCard.nameDraft = value; root.setField(actionCard.index, "name", value); }
                    }

                    FieldLabel { text: "Icon" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "bolt"
                        text: actionCard.iconDraft
                        onEdited: value => { actionCard.iconDraft = value; root.setField(actionCard.index, "icon", value); }
                    }

                    FieldLabel { text: "Description" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "What this action does"
                        text: actionCard.descriptionDraft
                        onEdited: value => { actionCard.descriptionDraft = value; root.setField(actionCard.index, "description", value); }
                    }

                    FieldLabel { text: "Command" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "tool --flag value"
                        text: actionCard.commandDraft
                        onEdited: value => { actionCard.commandDraft = value; root.setCommand(actionCard.index, value); }
                    }

                    FieldLabel { text: "Autocomplete" }
                    SettingDropdown {
                        Layout.fillWidth: true
                        implicitWidth: 220
                        options: root.autocompleteOptions
                        current: Editors.launcherModeFromCommand(actionCard.modelData.command, "autocomplete")
                        onSelected: value => {
                            const tokens = Editors.launcherCommandWithMode(actionCard.modelData.command, "autocomplete", value);
                            actionCard.commandDraft = Editors.formatCommandTokens(tokens);
                            root.setCommandTokens(actionCard.index, tokens);
                        }
                    }

                    FieldLabel { text: "Set mode" }
                    SettingDropdown {
                        Layout.fillWidth: true
                        implicitWidth: 220
                        options: root.setModeOptions
                        current: Editors.launcherModeFromCommand(actionCard.modelData.command, "setMode")
                        onSelected: value => {
                            const tokens = Editors.launcherCommandWithMode(actionCard.modelData.command, "setMode", value);
                            actionCard.commandDraft = Editors.formatCommandTokens(tokens);
                            root.setCommandTokens(actionCard.index, tokens);
                        }
                    }
                }

                CaptionText {
                    Layout.fillWidth: true
                    text: "Autocomplete and Set mode write equivalent command tokens ([\"autocomplete\", …], [\"setMode\", …]); Command is the source of truth and updates both dropdowns."
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        PillButton {
            text: "Add action"
            icon: "add"
            filled: true
            interactive: root.interactive
            onClicked: root.addRow()
        }
    }
}
