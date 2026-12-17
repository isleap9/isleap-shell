import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Breadcrumb header of the file picker: up button and clickable path pills.
Rectangle {
    id: root

    required property var picker

    color: Colors.surface_container
    implicitHeight: inner.implicitHeight + 24
    implicitWidth: inner.implicitWidth + 24

    RowLayout {
        id: inner

        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        Item {
            implicitWidth: implicitHeight
            implicitHeight: upIcon.implicitHeight + 8

            DashState {
                anchors.fill: parent
                radius: 12
                disabled: root.picker.cwd.length <= 1
                onClicked: root.picker.cwd = root.picker.cwd.slice(0, root.picker.cwd.length - 1)
            }

            DIcon {
                id: upIcon

                anchors.centerIn: parent
                icon: "drive_folder_upload"
                size: 15
                grade: 200
                color: root.picker.cwd.length <= 1 ? Colors.outline : Colors.on_surface
            }
        }

        Rectangle {
            Layout.fillWidth: true
            radius: 12
            color: Colors.surface_container_high
            implicitHeight: pathRow.implicitHeight + 8

            RowLayout {
                id: pathRow

                anchors.fill: parent
                anchors.topMargin: 4
                anchors.bottomMargin: 4
                anchors.rightMargin: 4
                spacing: 8

                Repeater {
                    model: root.picker.cwd

                    RowLayout {
                        id: folder

                        required property string modelData
                        required property int index
                        readonly property bool current: folder.index >= root.picker.cwd.length - 1

                        spacing: 0

                        DText {
                            visible: folder.index > 0
                            Layout.rightMargin: 8
                            text: "/"
                            size: 12
                            weight: Font.Bold
                            color: Colors.on_surface_variant
                        }

                        Item {
                            implicitWidth: folderRow.implicitWidth + 24
                            implicitHeight: folderRow.implicitHeight + 8

                            DashState {
                                anchors.fill: parent
                                radius: 12
                                disabled: folder.current
                                onClicked: root.picker.cwd = root.picker.cwd.slice(0, folder.index + 1)
                            }

                            Row {
                                id: folderRow

                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4

                                DIcon {
                                    visible: folder.index === 0 && folder.modelData === "Home"
                                    anchors.verticalCenter: parent.verticalCenter
                                    icon: "home"
                                    size: 15
                                    fill: 1
                                    color: root.picker.cwd.length === 1 ? Colors.on_surface : Colors.on_surface_variant
                                }

                                DText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: folder.modelData
                                    size: 12
                                    weight: Font.Bold
                                    color: folder.current ? Colors.on_surface : Colors.on_surface_variant
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }
        }
    }
}
