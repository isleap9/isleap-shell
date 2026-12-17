import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.config
import qs.services

// Label + description on the left, a control on the right. Children declared
// inside a SettingRow are placed in the control slot.
Item {
    id: root


    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property string label: ""
    property string description: ""
    property string icon: ""
    default property alias control: controlLayout.data

    implicitWidth: 360
    implicitHeight: row.implicitHeight
    opacity: enabled ? 1 : 0.45

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    RowLayout {
        id: row
        width: parent.width
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        StyledRect {
            visible: root.icon.length > 0
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            Layout.alignment: Qt.AlignVCenter
            radius: 18
            color: Colors.surface_container_highest

            MaterialIcon {
                anchors.centerIn: parent
                icon: root.icon
                size: 20
                color: Colors.on_surface_variant
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: root.label
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
                font.weight: screenTokens.fonts.weightRegular
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: root.description.length > 0
                text: root.description
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                wrapMode: Text.WordWrap
            }
        }

        RowLayout {
            id: controlLayout
            Layout.alignment: Qt.AlignVCenter
            spacing: 8
        }
    }
}
