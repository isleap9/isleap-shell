import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsEditors.js" as Editors

// Editable list of battery warning level objects. Emits `edited(list)` with
// fresh copies whenever a row is added, changed or removed; `value` is never
// mutated.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var value: []
    property bool interactive: true

    signal edited(var list)

    property var rows: []

    readonly property var addDefaults: ({
        level: 15,
        title: "Low battery",
        message: "",
        icon: "battery_android_frame_2",
        critical: false
    })

    implicitWidth: 360
    spacing: 8
    enabled: root.interactive

    component CaptionText: Text {
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
    }

    component FieldLabel: Text {
        Layout.preferredWidth: 124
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

    function normalizeWarn(row): var {
        const source = row !== null && typeof row === "object" && !Array.isArray(row) ? row : {};
        const copy = {
            level: Math.round(Editors.clampNumber(source.level, 1, 100, 15)),
            title: typeof source.title === "string" ? source.title : "Low battery",
            message: typeof source.message === "string" ? source.message : "",
            icon: typeof source.icon === "string" ? source.icon : "battery_android_frame_2",
            critical: typeof source.critical === "boolean" ? source.critical : false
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
        const next = Editors.asArray(root.value).map(row => normalizeWarn(row));
        if (next.length === root.rows.length && JSON.stringify(next) === JSON.stringify(root.rows))
            return;
        root.rows = next;
    }

    function mutate(index: int, field: string, value, replaceModel: bool): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        if (replaceModel) {
            const copy = cloneRows();
            copy[index][field] = value;
            root.rows = copy;
        } else {
            root.rows[index][field] = value;
        }
        commit();
    }

    function setBoolean(index: int, field: string, checked: bool): void {
        root.mutate(index, field, checked === true, true);
    }

    function setLevel(index: int, value): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        if (typeof value === "string" && value.trim().length === 0)
            return;
        const parsed = Number(value);
        if (isNaN(parsed))
            return;
        const level = Math.round(Editors.clampNumber(parsed, 1, 100, 15));
        root.mutate(index, "level", level, true);
    }

    function setField(index: int, field: string, text: string): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        root.mutate(index, field, text === undefined || text === null ? "" : String(text), false);
    }

    function addRow(): void {
        if (!root.interactive)
            return;
        const copy = cloneRows();
        copy.push(normalizeWarn(root.addDefaults));
        root.rows = copy;
        commit();
    }

    function removeRow(index: int): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        const copy = cloneRows();
        copy.splice(index, 1);
        root.rows = copy;
        commit();
    }

    Component.onCompleted: root.syncFromValue()
    onValueChanged: Qt.callLater(root.syncFromValue)

    Repeater {
        id: warnRepeater
        model: root.rows

        delegate: StyledRect {
            id: warnCard
            required property var modelData
            required property int index
            property string titleDraft: String(modelData.title || "")
            property string messageDraft: String(modelData.message || "")
            property string iconDraft: String(modelData.icon || "")

            Layout.fillWidth: true
            implicitHeight: warnLayout.implicitHeight + 24
            radius: 16
            color: Colors.surface_container_highest

            ColumnLayout {
                id: warnLayout
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    BodyText {
                        Layout.fillWidth: true
                        text: "Warning " + (warnCard.index + 1)
                    }

                    CaptionText { text: "Critical" }

                    M3Switch {
                        checked: warnCard.modelData.critical === true
                        onToggled: checked => root.setBoolean(warnCard.index, "critical", checked)
                    }

                    IconButton {
                        diameter: 32
                        iconSize: 18
                        icon: "delete"
                        background: Colors.surface_container_high
                        foreground: Colors.on_surface_variant
                        onClicked: root.removeRow(warnCard.index)
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 8

                    FieldLabel { text: "Level (%)" }
                    SettingStepper {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 180
                        from: 1
                        to: 100
                        step: 1
                        value: Number(warnCard.modelData.level) || 1
                        onChanged: value => root.setLevel(warnCard.index, value)
                    }

                    FieldLabel { text: "Title" }
                    SettingTextField {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        placeholderText: "Low battery"
                        text: warnCard.titleDraft
                        onEdited: value => { warnCard.titleDraft = value; root.setField(warnCard.index, "title", value); }
                    }

                    FieldLabel { text: "Message" }
                    SettingTextField {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        placeholderText: "Notification body"
                        text: warnCard.messageDraft
                        onEdited: value => { warnCard.messageDraft = value; root.setField(warnCard.index, "message", value); }
                    }

                    FieldLabel { text: "Icon" }
                    SettingTextField {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        placeholderText: "battery_android_frame_2"
                        text: warnCard.iconDraft
                        onEdited: value => { warnCard.iconDraft = value; root.setField(warnCard.index, "icon", value); }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        PillButton {
            text: "Add warning level"
            icon: "add"
            filled: true
            onClicked: root.addRow()
        }
    }
}
