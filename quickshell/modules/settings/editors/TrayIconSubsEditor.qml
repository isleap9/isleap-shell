import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsEditors.js" as Editors

// Editable list of tray icon substitution objects consumed by
// PopoutHelpers.resolveTrayIcon (id / icon / image). Emits `edited(list)`
// with fresh deep copies whenever a substitution is added, changed or
// removed; `value` is never mutated and unknown extra fields are preserved.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var value: []
    property var rows: []
    property bool interactive: true

    signal edited(var list)

    readonly property var addDefaults: ({
        id: "",
        icon: "",
        image: ""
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
        const sub = {
            id: source.id === undefined || source.id === null ? "" : String(source.id),
            icon: source.icon === undefined || source.icon === null ? "" : String(source.icon),
            image: source.image === undefined || source.image === null ? "" : String(source.image)
        };
        const known = ["id", "icon", "image"];
        for (const key of Object.keys(source)) {
            if (known.indexOf(key) === -1)
                sub[key] = copyValue(source[key]);
        }
        return sub;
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
        text: "No tray icon substitutions yet. Add one to replace a tray item icon by id."
        color: Colors.on_surface_variant
        font.family: root.screenTokens.fonts.ui
        font.pixelSize: root.screenTokens.fonts.caption
        wrapMode: Text.WordWrap
    }

    Repeater {
        id: subsRepeater
        model: root.rows

        delegate: StyledRect {
            id: subCard
            required property var modelData
            required property int index
            property string idDraft: String(modelData.id ?? "")
            property string iconDraft: String(modelData.icon ?? "")
            property string imageDraft: String(modelData.image ?? "")

            Layout.fillWidth: true
            implicitHeight: subLayout.implicitHeight + 24
            radius: 16
            color: Colors.surface_container_highest

            ColumnLayout {
                id: subLayout
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    BodyText {
                        Layout.fillWidth: true
                        text: "Substitution " + (subCard.index + 1)
                        elide: Text.ElideRight
                    }

                    CaptionText {
                        text: "Image wins over icon"
                    }

                    IconButton {
                        diameter: 32
                        iconSize: 18
                        icon: "delete"
                        background: Colors.surface_container_high
                        foreground: Colors.on_surface_variant
                        onClicked: root.removeRow(subCard.index)
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 8

                    FieldLabel { text: "Tray item id" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "Tray item id"
                        text: subCard.idDraft
                        onEdited: value => { subCard.idDraft = value; root.setField(subCard.index, "id", value); }
                    }

                    FieldLabel { text: "Icon" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "Themed icon name or raw path"
                        text: subCard.iconDraft
                        onEdited: value => { subCard.iconDraft = value; root.setField(subCard.index, "icon", value); }
                    }

                    FieldLabel { text: "Image" }
                    SettingTextField {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        placeholderText: "Image path or URL"
                        text: subCard.imageDraft
                        onEdited: value => { subCard.imageDraft = value; root.setField(subCard.index, "image", value); }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        PillButton {
            text: "Add substitution"
            icon: "add"
            filled: true
            interactive: root.interactive
            onClicked: root.addRow()
        }
    }
}
