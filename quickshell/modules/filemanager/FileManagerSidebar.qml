import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Left places panel: quick locations, Trash and mounted volumes, with a new
// window button in the header (SUPER + E also opens a fresh window).
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var places: []
    property var mounts: []
    property string currentPath: ""
    property string trashPath: ""
    property bool inTrash: false

    signal navigate(string path)

    implicitWidth: 224

    function isCurrent(path: string): bool {
        return !root.inTrash && root.currentPath === path;
    }

    Flickable {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 10
        anchors.topMargin: 20
        anchors.bottomMargin: 16
        clip: true
        contentWidth: width
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height

        Column {
            id: column
            width: parent.width
            spacing: 2

            // Header
            Item {
                width: parent.width
                height: 44

                StyledRect {
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    radius: 12
                    color: Colors.primary_container

                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: "folder"
                        size: 20
                        color: Colors.on_primary_container
                    }
                }

                Text {
                    x: 50
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Files"
                    color: Colors.on_surface
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 20
                    font.weight: Font.Medium
                }

                FmIconButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    diameter: 34
                    icon: "add"
                    tooltip: "New window (SUPER+E)"
                    onClicked: FileManager.launch("")
                }
            }

            Item { width: 1; height: 10 }

            Text {
                x: 12
                text: "Places"
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                font.weight: Font.Medium
            }

            Item { width: 1; height: 4 }

            Repeater {
                model: root.places

                delegate: SidebarRow {
                    required property var modelData
                    width: column.width
                    icon: modelData.icon
                    label: modelData.label
                    selected: modelData.kind === "trash"
                        ? root.inTrash || (root.trashPath.length > 0 && root.currentPath === root.trashPath)
                        : root.isCurrent(modelData.path)
                    onClicked: {
                        if (modelData.kind === "trash" && !modelData.path)
                            return;
                        root.navigate(modelData.path);
                    }
                }
            }

            Item {
                visible: root.mounts.length > 0
                width: 1
                height: visible ? 18 : 0
            }

            Text {
                x: 12
                visible: root.mounts.length > 0
                text: "Devices"
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                font.weight: Font.Medium
            }

            Item {
                visible: root.mounts.length > 0
                width: 1
                height: visible ? 4 : 0
            }

            Repeater {
                model: root.mounts

                delegate: SidebarRow {
                    required property var modelData
                    width: column.width
                    icon: modelData.icon
                    label: modelData.label
                    selected: root.isCurrent(modelData.path)
                    onClicked: root.navigate(modelData.path)
                }
            }
        }
    }

    component SidebarRow: Item {
        id: row

        property string icon: "folder"
        property string label: ""
        property bool selected: false

        signal clicked

        height: 40

        StyledRect {
            anchors.fill: parent
            radius: height / 2
            color: row.selected
                ? Colors.secondary_container
                : mouse.containsMouse ? Colors.surface_container_high : "transparent"

            Behavior on color {
                CAnim {}
            }
        }

        MaterialIcon {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            icon: row.icon
            size: 20
            color: row.selected ? Colors.on_secondary_container : Colors.on_surface_variant

            Behavior on color {
                CAnim {}
            }
        }

        Text {
            x: 46
            width: parent.width - 46 - 12
            anchors.verticalCenter: parent.verticalCenter
            text: row.label
            elide: Text.ElideRight
            color: row.selected ? Colors.on_secondary_container : Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.body
            font.weight: row.selected ? screenTokens.fonts.weightMedium : screenTokens.fonts.weightRegular
        }

        StateLayer {
            radius: row.height / 2
            hovered: mouse.containsMouse
            pressed: mouse.pressed
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.clicked()
        }
    }
}
