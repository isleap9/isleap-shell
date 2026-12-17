pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property alias playing: props.playing

    PersistentProperties {
        id: props
        property bool playing: true
        reloadableId: "background"
    }
}
