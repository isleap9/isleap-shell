import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Bottom bar of the file picker: filter description and Select / Cancel
// buttons in surfaceContainerHigh pills.
Rectangle {
    id: root

    required property var picker
    required property var grid

    color: Colors.surface_container
    implicitHeight: inner.implicitHeight + 24

    readonly property bool selectEnabled: root.picker.folderMode || root.grid.selectionValid

    function filterText(): string {
        if (root.picker.folderMode)
            return root.picker.filterLabel;
        const patterns = (root.picker.filters ?? []).map(filter => "*." + filter).join(", ");
        return root.picker.filterLabel + " (" + patterns + ")";
    }

    RowLayout {
        id: inner

        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        DText {
            text: "Filter:"
            size: 12
            color: Colors.on_surface
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.rightMargin: 12
            radius: 12
            color: Colors.surface_container_high

            DText {
                anchors.fill: parent
                anchors.margins: 12
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: root.filterText()
                size: 12
                color: Colors.on_surface
            }
        }

        Rectangle {
            implicitWidth: selectText.implicitWidth + 24
            implicitHeight: selectText.implicitHeight + 24
            radius: 12
            color: Colors.surface_container_high

            DashState {
                anchors.fill: parent
                radius: 12
                color: Colors.on_surface
                disabled: !root.selectEnabled
                onClicked: root.picker.acceptCurrent()
            }

            DText {
                id: selectText

                anchors.centerIn: parent
                text: "Select"
                size: 12
                color: root.selectEnabled ? Colors.on_surface : Colors.outline
            }
        }

        Rectangle {
            implicitWidth: cancelText.implicitWidth + 24
            implicitHeight: cancelText.implicitHeight + 24
            radius: 12
            color: Colors.surface_container_high

            DashState {
                anchors.fill: parent
                radius: 12
                color: Colors.on_surface
                onClicked: root.picker.rejectDialog()
            }

            DText {
                id: cancelText

                anchors.centerIn: parent
                text: "Cancel"
                size: 12
                color: Colors.on_surface
            }
        }
    }
}
