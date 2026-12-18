import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsEditors.js" as Editors

// Editable list of idle timeout objects. Action fields accept either a command
// string or an argv array (ActionField helpers below). Emits `edited(list)`
// with fresh copies whenever a row is added, changed or removed; `value` is
// never mutated.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var value: []
    property bool interactive: true

    signal edited(var list)

    property var rows: []

    readonly property var addDefaults: ({
        enabled: true,
        timeout: 300,
        idleAction: "dpms off",
        returnAction: null,
        inhibitWhenAudio: false,
        inhibitWhenCharging: false,
        respectInhibitors: true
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

    function normalizeTimeout(row): var {
        const source = row !== null && typeof row === "object" && !Array.isArray(row) ? row : {};
        const copy = {
            enabled: typeof source.enabled === "boolean" ? source.enabled : true,
            timeout: Editors.clampNumber(source.timeout, 0, 86400, 300),
            idleAction: source.idleAction === undefined ? "" : copyValue(source.idleAction),
            returnAction: source.returnAction === undefined ? null : copyValue(source.returnAction),
            inhibitWhenAudio: typeof source.inhibitWhenAudio === "boolean" ? source.inhibitWhenAudio : false,
            inhibitWhenCharging: typeof source.inhibitWhenCharging === "boolean" ? source.inhibitWhenCharging : false,
            respectInhibitors: typeof source.respectInhibitors === "boolean" ? source.respectInhibitors : true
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
        const next = Editors.asArray(root.value).map(row => normalizeTimeout(row));
        if (next.length === root.rows.length && JSON.stringify(next) === JSON.stringify(root.rows))
            return;
        root.rows = next;
    }

    // ActionField helper: strings display as-is; arrays display as comma-joined
    // tokens and parse back to argv arrays. Empty input stores null when the
    // previous value was null, otherwise "".
    function actionText(value): string {
        if (Array.isArray(value))
            return value.join(", ");
        return value === null || value === undefined ? "" : String(value);
    }

    function toArray(text): var {
        return String(text === undefined || text === null ? "" : text)
            .split(/[\n,]+/)
            .map(token => token.trim())
            .filter(token => token.length > 0);
    }

    function actionField(previous, text): var {
        if (Array.isArray(previous))
            return toArray(text);
        const trimmed = String(text === undefined || text === null ? "" : text).trim();
        if (trimmed.length === 0)
            return previous === null || previous === undefined ? null : "";
        return trimmed;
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

    function setTimeoutValue(index: int, value): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        if (typeof value === "string" && value.trim().length === 0)
            return;
        const parsed = Number(value);
        if (isNaN(parsed))
            return;
        const timeout = Math.round(Editors.clampNumber(parsed, 0, 86400, 300));
        root.mutate(index, "timeout", timeout, true);
    }

    function setAction(index: int, field: string, text: string): void {
        if (!root.interactive || index < 0 || index >= root.rows.length)
            return;
        root.mutate(index, field, actionField(root.rows[index][field], text), false);
    }

    function addRow(): void {
        if (!root.interactive)
            return;
        const copy = cloneRows();
        copy.push(normalizeTimeout(root.addDefaults));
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
        id: timeoutsRepeater
        model: root.rows

        delegate: StyledRect {
            id: timeoutCard
            required property var modelData
            required property int index
            property string idleActionDraft: root.actionText(modelData.idleAction)
            property string returnActionDraft: root.actionText(modelData.returnAction)

            Layout.fillWidth: true
            implicitHeight: timeoutLayout.implicitHeight + 24
            radius: 16
            color: Colors.surface_container_highest

            ColumnLayout {
                id: timeoutLayout
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    BodyText {
                        Layout.fillWidth: true
                        text: "Timeout " + (timeoutCard.index + 1)
                    }

                    CaptionText { text: timeoutCard.modelData.enabled ? "Enabled" : "Disabled" }

                    M3Switch {
                        checked: timeoutCard.modelData.enabled === true
                        onToggled: checked => root.setBoolean(timeoutCard.index, "enabled", checked)
                    }

                    IconButton {
                        diameter: 32
                        iconSize: 18
                        icon: "delete"
                        background: Colors.surface_container_high
                        foreground: Colors.on_surface_variant
                        onClicked: root.removeRow(timeoutCard.index)
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 8

                    FieldLabel { text: "Timeout (seconds)" }
                    SettingStepper {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 180
                        from: 0
                        to: 86400
                        step: 30
                        value: Number(timeoutCard.modelData.timeout) || 0
                        onChanged: value => root.setTimeoutValue(timeoutCard.index, value)
                    }

                    FieldLabel { text: "Idle action" }
                    SettingTextField {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        placeholderText: "lock"
                        text: timeoutCard.idleActionDraft
                        onEdited: value => { timeoutCard.idleActionDraft = value; root.setAction(timeoutCard.index, "idleAction", value); }
                    }

                    FieldLabel { text: "Return action" }
                    SettingTextField {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        placeholderText: "Optional command or argv tokens"
                        text: timeoutCard.returnActionDraft
                        onEdited: value => { timeoutCard.returnActionDraft = value; root.setAction(timeoutCard.index, "returnAction", value); }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    RowLayout {
                        spacing: 6
                        CaptionText { text: "Inhibit when audio plays" }
                        M3Switch { checked: timeoutCard.modelData.inhibitWhenAudio === true; onToggled: checked => root.setBoolean(timeoutCard.index, "inhibitWhenAudio", checked) }
                    }
                    RowLayout {
                        spacing: 6
                        CaptionText { text: "Inhibit when charging" }
                        M3Switch { checked: timeoutCard.modelData.inhibitWhenCharging === true; onToggled: checked => root.setBoolean(timeoutCard.index, "inhibitWhenCharging", checked) }
                    }
                    RowLayout {
                        spacing: 6
                        CaptionText { text: "Respect inhibitors" }
                        M3Switch { checked: timeoutCard.modelData.respectInhibitors === true; onToggled: checked => root.setBoolean(timeoutCard.index, "respectInhibitors", checked) }
                    }
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        PillButton {
            text: "Add timeout"
            icon: "add"
            filled: true
            onClicked: root.addRow()
        }
    }
}
