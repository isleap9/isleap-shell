pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property alias expandedNotifs: props.expandedNotifs

    PersistentProperties {
        id: props
        property list<string> expandedNotifs: []
        reloadableId: "sidebar"
    }
}
