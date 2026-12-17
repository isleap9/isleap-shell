pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.config
import qs.services

// Scrollable launcher result list with selection, enter hint and empty state.
Item {
    id: root

    property var results: []
    property int selectedIndex: 0
    property int maxVisibleRows: 4
    property real rowHeight: 64
    property bool active: false
    property bool wallpaperMode: false
    property string emptyText: "No results"

    signal indexHovered(int index)
    signal activated(int index)

    readonly property int rowsCount: Math.max(1, Math.min(results.length, maxVisibleRows || 1))
    readonly property int listHeight: rowsCount * rowHeight
    readonly property bool overflow: results.length > maxVisibleRows

    visible: opacity > 0.001

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    function ensureSelected(): void {
        if (list.count > 0)
            list.positionViewAtIndex(Math.min(root.selectedIndex, list.count - 1), ListView.Contain);
    }

    onResultsChanged: Qt.callLater(() => root.ensureSelected())
    onSelectedIndexChanged: root.ensureSelected()

    ListView {
        id: list

        y: 0
        width: root.width
        height: root.listHeight
        clip: true
        model: root.results
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: root.overflow

        add: Transition {
            Anim {
                property: "opacity"
                from: 0
                to: 1
                type: Anim.DefaultEffects
            }
        }
        remove: Transition {
            Anim {
                property: "opacity"
                from: 1
                to: 0
                type: Anim.DefaultEffects
            }
        }
        move: Transition {
            Anim {
                property: "y"
            }
            Anim {
                property: "opacity"
                to: 1
                type: Anim.DefaultEffects
            }
        }
        displaced: Transition {
            Anim {
                property: "y"
            }
            Anim {
                property: "opacity"
                to: 1
                type: Anim.DefaultEffects
            }
        }

        delegate: Item {
            id: row

            required property var modelData
            required property int index
            readonly property bool selected: root.selectedIndex === index

            width: list.width
            height: root.rowHeight

            StyledRect {
                anchors.fill: parent
                radius: Appearance.radii.card
                color: Colors.secondary_container
                opacity: row.selected ? 1 : 0

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
            }

            StyledRect {
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 44
                height: 44
                radius: 22
                color: row.selected ? Colors.surface_container_highest : Colors.surface_container_high

                Image {
                    id: appIcon
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    source: row.modelData.iconImage || ""
                    sourceSize.width: 48
                    sourceSize.height: 48
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    visible: status === Image.Ready && source != ""
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: !appIcon.visible && !row.modelData.emoji
                    icon: row.modelData.icon || "apps"
                    size: 24
                    color: row.selected ? Colors.on_secondary_container : Colors.on_surface
                }

                Text {
                    anchors.centerIn: parent
                    visible: !!row.modelData.emoji
                    text: row.modelData.emoji || ""
                    font.pixelSize: 22
                }
            }

            Item {
                x: 68
                width: row.width - 68 - (row.modelData.favourite ? 126 : 100)
                height: nameText.implicitHeight + descriptionText.implicitHeight + 2
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    id: nameText
                    width: parent.width
                    text: row.modelData.name
                    color: row.selected ? Colors.on_secondary_container : Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    elide: Text.ElideRight

                    Behavior on color {
                        CAnim {}
                    }
                }

                Text {
                    id: descriptionText
                    y: nameText.implicitHeight + 2
                    width: parent.width
                    text: row.modelData.description
                    color: row.selected ? Colors.on_secondary_container : Colors.on_surface_variant
                    opacity: row.selected ? 0.8 : 1
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 13
                    elide: Text.ElideRight

                    Behavior on color {
                        CAnim {}
                    }
                }
            }

            StyledRect {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: enterRow.implicitWidth + 20
                implicitHeight: 28
                radius: 14
                color: Colors.surface_container
                opacity: row.selected ? 1 : 0

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }

                Row {
                    id: enterRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Enter"
                        color: Colors.on_surface_variant
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "keyboard_return"
                        size: 16
                        color: Colors.on_surface_variant
                    }
                }
            }

            MaterialIcon {
                visible: !!row.modelData.favourite
                anchors.right: parent.right
                anchors.rightMargin: 96
                anchors.verticalCenter: parent.verticalCenter
                icon: "favorite"
                size: 18
                color: Colors.primary
            }

            StateLayer {
                radius: Appearance.radii.card
                hovered: rowMouse.containsMouse
                pressed: rowMouse.pressed
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.indexHovered(row.index)
                onClicked: root.activated(row.index)
            }
        }
    }

    ScrollBar {
        flickable: list
        x: root.width - 14
        y: list.y
        width: 14
        height: list.height
        visible: root.overflow && !root.wallpaperMode && list.contentHeight > list.height
        wheelStep: root.rowHeight * 3
        z: 20
    }

    Text {
        visible: opacity > 0.001
        opacity: !root.wallpaperMode && root.results.length === 0 ? 1 : 0
        scale: opacity > 0.5 ? 1 : 0.9
        x: 68
        anchors.verticalCenter: parent.top
        anchors.verticalCenterOffset: root.rowHeight / 2
        text: root.emptyText
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.body

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
        Behavior on scale {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
    }
}
