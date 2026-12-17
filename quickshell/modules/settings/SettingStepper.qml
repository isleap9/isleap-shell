import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// − value + numeric stepper used for monitor scale and HDR brightness.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property real value: 0
    property real from: 0
    property real to: 100
    property real step: 1
    property int decimals: 0
    property string suffix: ""

    signal changed(real newValue)

    implicitWidth: 150
    implicitHeight: 40

    function bump(dir: real): void {
        const v = Math.min(root.to, Math.max(root.from, root.value + dir * root.step));
        const rounded = Number(v.toFixed(root.decimals));
        if (rounded !== root.value)
            root.changed(rounded);
    }

    StyledRect {
        anchors.fill: parent
        radius: height / 2
        color: Colors.surface_container_highest
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40

            MaterialIcon {
                anchors.centerIn: parent
                icon: "remove"
                size: 18
                color: root.value > root.from ? Colors.on_surface : Colors.outline
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.value > root.from
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.bump(-1)
            }
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Number(root.value).toFixed(root.decimals) + root.suffix
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
            font.weight: screenTokens.fonts.weightMedium
        }

        Item {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40

            MaterialIcon {
                anchors.centerIn: parent
                icon: "add"
                size: 18
                color: root.value < root.to ? Colors.on_surface : Colors.outline
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.value < root.to
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.bump(1)
            }
        }
    }
}
