pragma ComponentBehavior: Bound

import QtQuick
import qs.components

// Filter chip row for the launcher. Emits the clicked category name.
Row {
    id: root

    property var categories: []
    property string current: ""
    property bool wallpaperMode: false

    signal selected(string name)

    spacing: 8

    Repeater {
        model: root.categories

        delegate: Chip {
            required property string modelData
            label: modelData
            selected: root.wallpaperMode
                ? modelData === "Wallpapers"
                : root.current === modelData
            onClicked: root.selected(modelData)
        }
    }
}
