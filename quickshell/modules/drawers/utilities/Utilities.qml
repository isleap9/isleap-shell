import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.config
import qs.services

// Card stack shown inside the bottom-right utilities drawer. Each card can be
// toggled independently in Config.utilities.cards.
ColumnLayout {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    property bool active: false

    readonly property bool anyCardEnabled: screenCfg.utilities.cards.keepAwake
        || screenCfg.utilities.cards.recorder
        || screenCfg.utilities.cards.quickToggles

    implicitWidth: 406
    spacing: 12

    KeepAwakeCard {
        visible: screenCfg.utilities.cards.keepAwake
        Layout.fillWidth: true
    }

    RecorderCard {
        visible: screenCfg.utilities.cards.recorder
        Layout.fillWidth: true
        active: root.active
    }

    QuickTogglesCard {
        visible: screenCfg.utilities.cards.quickToggles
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
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.body
    }
}
