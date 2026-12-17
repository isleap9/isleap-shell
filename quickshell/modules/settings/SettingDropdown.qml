import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Material 3 select/dropdown for settings pages. Options are
// [{ value, label }]. The menu is drawn in the window overlay so scroll
// containers never clip it.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var options: []
    property var current: null
    property int maxMenuHeight: 360
    signal selected(var value)

    readonly property var currentOption: {
        for (const option of options) {
            if (String(option.value) === String(root.current))
                return option;
        }
        return null;
    }
    property bool open: false

    implicitWidth: 200
    implicitHeight: 40

    function pick(option): void {
        root.open = false;
        if (option && String(option.value) !== String(root.current))
            root.selected(option.value);
    }

    onOpenChanged: {
        if (!root.open)
            return;
        // mapToItem is not a reactive binding: it must be sampled after the
        // layout/scroll position settles, not once at component creation.
        Qt.callLater(() => {
            if (root.open)
                menu.at = root.mapToItem(overlay, 0, 0);
        });
        const options = root.options ?? [];
        let index = 0;
        for (let i = 0; i < options.length; i++) {
            if (String(options[i].value) === String(root.current)) {
                index = i;
                break;
            }
        }
        list.currentIndex = index;
        list.positionViewAtIndex(index, ListView.Center);
        list.forceActiveFocus();
    }

    StyledRect {
        id: field
        anchors.fill: parent
        radius: root.open ? 12 : 20
        color: Colors.surface_container_highest
        border.width: root.open ? 1 : 0
        border.color: Colors.primary

        Behavior on radius {
            Anim {
                type: Anim.DefaultEffects
            }
        }
        Behavior on border.width {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 8
        spacing: 6

        Text {
            Layout.fillWidth: true
            text: root.currentOption ? root.currentOption.label : String(root.current ?? "Choose…")
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
            elide: Text.ElideRight
        }

        MaterialIcon {
            Layout.preferredWidth: 22
            horizontalAlignment: Text.AlignHCenter
            icon: "expand_more"
            size: 20
            color: root.open ? Colors.primary : Colors.on_surface_variant
        }
    }

    StateLayer {
        radius: field.radius
        hovered: fieldMouse.containsMouse
        pressed: fieldMouse.pressed
    }

    MouseArea {
        id: fieldMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.open = !root.open
    }

    Item {
        id: overlay
        parent: root.Window.contentItem
        anchors.fill: parent
        z: 1000
        visible: root.open || menu.opacity > 0.001

        Connections {
            target: overlay
            function onWidthChanged() {
                if (root.open)
                    menu.at = root.mapToItem(overlay, 0, 0);
            }
            function onHeightChanged() {
                if (root.open)
                    menu.at = root.mapToItem(overlay, 0, 0);
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.open
            acceptedButtons: Qt.AllButtons
            onPressed: root.open = false
            onWheel: root.open = false
        }

        StyledRect {
            id: menu

            property point at: Qt.point(0, 0)
            readonly property real spaceBelow: overlay.height - (at.y + root.height + 6) - 8
            readonly property real spaceAbove: at.y - 6 - 8
            readonly property real natural: Math.max(list.contentHeight, 44) + 12
            readonly property bool above: natural > spaceBelow && spaceAbove > spaceBelow

            x: Math.max(8, Math.min(at.x + root.width - width, overlay.width - width - 8))
            y: above ? at.y - height - 6 : at.y + root.height + 6
            width: Math.max(root.width, 240)
            height: Math.min(natural, root.maxMenuHeight, above ? spaceAbove : spaceBelow)
            radius: 16
            color: Colors.surface_container
            border.width: 1
            border.color: Colors.outline_variant
            opacity: root.open ? 1 : 0
            scale: root.open ? 1 : 0.9
            transformOrigin: above ? Item.Bottom : Item.Top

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

            ListView {
                id: list
                anchors.fill: parent
                anchors.margins: 6
                clip: true
                model: root.options
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                keyNavigationEnabled: true

                Keys.onEscapePressed: root.open = false
                Keys.onReturnPressed: root.pick(root.options[currentIndex])
                Keys.onEnterPressed: root.pick(root.options[currentIndex])

                delegate: Item {
                    id: row

                    required property var modelData
                    required property int index
                    readonly property bool chosen: String(modelData.value) === String(root.current)

                    width: list.width
                    height: 42

                    StyledRect {
                        anchors.fill: parent
                        radius: 12
                        color: row.chosen
                            ? Colors.secondary_container
                            : (rowMouse.containsMouse || (list.activeFocus && list.currentIndex === row.index))
                                ? Colors.surface_container_high
                                : "transparent"

                        Behavior on color {
                            CAnim {}
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.label
                            color: row.chosen ? Colors.on_secondary_container : Colors.on_surface
                            font.family: screenTokens.fonts.ui
                            font.pixelSize: screenTokens.fonts.secondary
                            font.weight: row.chosen ? screenTokens.fonts.weightMedium : screenTokens.fonts.weightRegular
                            elide: Text.ElideRight
                        }

                        MaterialIcon {
                            visible: row.chosen
                            icon: "check"
                            size: 18
                            color: Colors.primary
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pick(row.modelData)
                    }
                }
            }
        }
    }
}
