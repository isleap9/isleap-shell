import QtQuick
import Quickshell
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../../services/KbLayoutParse.js" as KbParse

ColumnLayout {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    spacing: 8
    implicitWidth: 320

    Component.onCompleted: {
        Keyboard.refreshLayouts();
        if (Keyboard.layouts.length > 4 && screenCfg.utilities.toasts.kbLimit)
            Toaster.toast("Keyboard layout limit", "XKB supports only 4 layouts at a time", "warning");
    }

    Text {
        Layout.fillWidth: true
        text: "Keyboard layouts"
        color: Colors.on_surface
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.body
        font.weight: screenTokens.fonts.weightMedium
    }

    ListView {
        id: list

        Layout.fillWidth: true
        visible: count > 0
        clip: true
        interactive: true
        implicitHeight: Math.min(contentHeight, 320)
        spacing: 4
        model: KbParse.visibleLayouts(Keyboard.layouts, Keyboard.activeLayoutIndex)

        delegate: Item {
            id: layoutRow

            required property var modelData

            readonly property bool isDisabled: KbParse.isLayoutDisabled(modelData.layoutIndex)

            width: ListView.view.width
            height: 36

            DashState {
                anchors.fill: parent
                radius: 18
                color: Colors.on_surface
                disabled: layoutRow.isDisabled
                onClicked: Keyboard.switchToLayout(layoutRow.modelData.layoutIndex)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.rightMargin: 12
                text: layoutRow.modelData.label
                elide: Text.ElideRight
                opacity: layoutRow.isDisabled ? 0.4 : 1
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
            }

            HoverHandler {
                id: rowHover
            }

            ToolTip.visible: layoutRow.isDisabled && rowHover.hovered
            ToolTip.text: "XKB limitation: maximum 4 layouts allowed"
        }
    }

    Rectangle {
        Layout.fillWidth: true
        visible: Keyboard.activeLayoutLabel.length > 0
        implicitHeight: 1
        color: Colors.on_surface_variant
        opacity: 0.35
    }

    RowLayout {
        id: activeRow

        visible: Keyboard.activeLayoutLabel.length > 0
        Layout.fillWidth: true
        spacing: 8

        MaterialIcon {
            icon: "keyboard"
            size: 20
            color: Colors.primary
        }

        Text {
            Layout.fillWidth: true
            text: Keyboard.activeLayoutLabel
            elide: Text.ElideRight
            color: Colors.primary
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.body
            font.weight: screenTokens.fonts.weightMedium
        }
    }

    Text {
        Layout.fillWidth: true
        visible: Keyboard.layouts.length === 0
        text: "Keyboard layouts unavailable"
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
    }
}
