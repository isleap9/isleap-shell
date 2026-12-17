pragma ComponentBehavior: Bound

import QtQuick
import qs.components

// Filter chip row for the launcher. Emits the clicked category name.
Row {
    id: root

    property var categories: []
    property string current: ""
    property bool wallpaperMode: false
    property string mode: ""

    signal selected(string name)

    readonly property string active: (root.mode === "wallpaper" || root.wallpaperMode) ? "Wallpapers"
        : root.mode === "actions" ? "Actions"
        : root.mode === "apps" ? "Apps"
        : (root.mode === "auto" || root.mode === "" ? root.current : "")

    spacing: 8

    Repeater {
        model: root.categories

        delegate: Chip {
            required property string modelData
            label: modelData
            selected: modelData === root.active
            onClicked: root.selected(modelData)
        }
    }
}
