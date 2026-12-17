import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// Card stack shown inside the bottom-right utilities drawer. Each card can be
// toggled independently in Config.utilities.cards.
ColumnLayout {
    id: root

    property bool active: false

    readonly property bool anyCardEnabled: Config.utilities.cards.keepAwake
        || Config.utilities.cards.recorder
        || Config.utilities.cards.quickToggles

    implicitWidth: 406
    spacing: 12

    KeepAwakeCard {
        visible: Config.utilities.cards.keepAwake
        Layout.fillWidth: true
    }

    RecorderCard {
        visible: Config.utilities.cards.recorder
        Layout.fillWidth: true
        active: root.active
    }

    QuickTogglesCard {
        visible: Config.utilities.cards.quickToggles
        Layout.fillWidth: true
    }

    Text {
        visible: !root.anyCardEnabled
        Layout.fillWidth: true
        Layout.topMargin: 12
        Layout.bottomMargin: 12
        text: "No utility cards enabled"
        horizontalAlignment: Text.AlignHCenter
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.body
    }
}
