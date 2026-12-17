import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

ColumnLayout {
    id: root

    spacing: 8
    implicitWidth: 220

    Text {
        Layout.fillWidth: true
        text: Keyboard.capsLock ? "Caps lock enabled" : "Caps lock disabled"
        color: Colors.on_surface
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.body
    }

    Text {
        Layout.fillWidth: true
        text: Keyboard.numLock ? "Num lock enabled" : "Num lock disabled"
        color: Colors.on_surface
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.body
    }
}
