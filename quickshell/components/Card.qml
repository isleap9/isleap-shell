import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

// Settings card on surface_container_high with optional title and subtitle.
Item {
    id: root


    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property string title: ""
    property string subtitle: ""
    property int padding: 20
    property int spacing: 14
    default property alias content: body.data

    implicitWidth: 360
    implicitHeight: layout.implicitHeight + root.padding * 2

    StyledRect {
        anchors.fill: parent
        radius: screenTokens.radii.card
        color: Colors.surface_container_high

        Behavior on color {
            CAnim {}
        }
    }

    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: root.padding
        spacing: root.spacing

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.title.length > 0 || root.subtitle.length > 0
            spacing: 3

            Text {
                Layout.fillWidth: true
                visible: root.title.length > 0
                text: root.title
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.sectionTitle
                font.weight: screenTokens.fonts.weightMedium
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                visible: root.subtitle.length > 0
                text: root.subtitle
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.secondary
                wrapMode: Text.WordWrap
            }
        }

        ColumnLayout {
            id: body
            Layout.fillWidth: true
            spacing: root.spacing
        }
    }
}
