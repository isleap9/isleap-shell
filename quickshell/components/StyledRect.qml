import QtQuick
import qs.config
import qs.services

// Rounded rectangle with Material 3 default surface color and radius.
Rectangle {
    color: Colors.surface_container
    radius: Appearance.radii.card
    antialiasing: true

    Behavior on color {
        CAnim {}
    }
}
