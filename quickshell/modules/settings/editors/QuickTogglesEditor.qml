import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsEditors.js" as Editors

// Reorderable list of the known utilities quick toggles. Emits `edited(list)`
// with fresh `{ id, enabled }` entries whenever a toggle is switched or moved;
// the input `value` is never mutated. Unknown entries stay after known ones.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var value: []
    property var rows: []

    signal edited(var list)

    readonly property var known: [
        { id: "wifi", icon: "wifi", label: "Wi-Fi" },
        { id: "bluetooth", icon: "bluetooth", label: "Bluetooth" },
        { id: "mic", icon: "mic", label: "Microphone" },
        { id: "settings", icon: "settings", label: "Settings" },
        { id: "gameMode", icon: "gamepad", label: "Game mode" },
        { id: "wallpaperPlaying", icon: "smart_display", label: "Wallpaper playback" },
        { id: "dnd", icon: "notifications_off", label: "Do not disturb" },
        { id: "vpn", icon: "vpn_key", label: "VPN" }
    ]

    implicitWidth: 480
    spacing: 8

    function definition(id): var {
        for (let i = 0; i < root.known.length; i++) {
            if (root.known[i].id === id)
                return root.known[i];
        }
        return null;
    }

    function labelFor(id): string {
        const def = root.definition(id);
        return def ? def.label : String(id);
    }

    function iconFor(id): string {
        const def = root.definition(id);
        return def ? def.icon : "tune";
    }

    function isKnown(id): bool {
        return root.definition(id) !== null;
    }

    function cloneRows(list): var {
        const out = [];
        for (let i = 0; i < list.length; i++)
            out.push({ id: String(list[i].id), enabled: list[i].enabled === true });
        return out;
    }

    function syncFromValue(): void {
        const next = Editors.normalizeQuickToggles(root.value);
        if (JSON.stringify(next) === JSON.stringify(root.rows))
            return;
        root.rows = next;
    }

    function commit(list): void {
        const next = cloneRows(list);
        root.rows = cloneRows(next);
        root.edited(next);
    }

    function toggle(index: int, enabled: bool): void {
        if (index < 0 || index >= root.rows.length)
            return;
        const next = cloneRows(root.rows);
        next[index].enabled = enabled;
        root.commit(next);
    }

    function move(index: int, delta: int): void {
        const target = index + delta;
        if (index < 0 || index >= root.rows.length || target < 0 || target >= root.rows.length)
            return;
        const next = cloneRows(root.rows);
        const item = next[index];
        next.splice(index, 1);
        next.splice(target, 0, item);
        root.commit(next);
    }

    Component.onCompleted: root.syncFromValue()
    onValueChanged: Qt.callLater(root.syncFromValue)

    Repeater {
        model: root.rows

        delegate: RowLayout {
            id: toggleRow
            required property var modelData
            required property int index

            Layout.fillWidth: true
            Layout.preferredHeight: 44
            spacing: 10

            StyledRect {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                Layout.alignment: Qt.AlignVCenter
                radius: 18
                color: Colors.surface_container_highest

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: root.iconFor(toggleRow.modelData.id)
                    size: 20
                    color: Colors.on_surface_variant
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: root.labelFor(toggleRow.modelData.id)
                    color: Colors.on_surface
                    font.family: root.screenTokens.fonts.ui
                    font.pixelSize: root.screenTokens.fonts.body
                    font.weight: root.screenTokens.fonts.weightMedium
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    visible: !root.isKnown(toggleRow.modelData.id)
                    text: "Custom toggle"
                    color: Colors.on_surface_variant
                    font.family: root.screenTokens.fonts.ui
                    font.pixelSize: root.screenTokens.fonts.caption
                }
            }

            IconButton {
                Layout.alignment: Qt.AlignVCenter
                diameter: 32
                iconSize: 18
                icon: "arrow_upward"
                enabled: toggleRow.index > 0
                onClicked: root.move(toggleRow.index, -1)
            }

            IconButton {
                Layout.alignment: Qt.AlignVCenter
                diameter: 32
                iconSize: 18
                icon: "arrow_downward"
                enabled: toggleRow.index < root.rows.length - 1
                onClicked: root.move(toggleRow.index, 1)
            }

            M3Switch {
                Layout.alignment: Qt.AlignVCenter
                checked: toggleRow.modelData.enabled
                onToggled: checked => root.toggle(toggleRow.index, checked)
            }
        }
    }
}
