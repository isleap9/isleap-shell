import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Material 3 segmented button. `options` is a list of { value, label }.
Item {
    id: root


    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var options: []
    property string value: ""
    property int segmentWidth: 88
    property int segmentHeight: 40

    signal selected(string value)

    readonly property int count: options ? options.length : 0
    readonly property int activeIndex: {
        for (let i = 0; i < count; i++) {
            const option = options[i];
            if ((option.value ?? option) === value)
                return i;
        }
        return -1;
    }

    implicitWidth: count * segmentWidth + 4
    implicitHeight: segmentHeight

    StyledRect {
        anchors.fill: parent
        radius: height / 2
        color: Colors.surface_container_highest

        Behavior on color {
            CAnim {}
        }
    }

    StyledRect {
        id: indicator
        visible: root.activeIndex >= 0
        y: 3
        x: 3 + root.activeIndex * root.segmentWidth
        width: root.segmentWidth - 6
        height: parent.height - 6
        radius: height / 2
        color: Colors.secondary_container

        Behavior on x {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
        Behavior on width {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
        Behavior on color {
            CAnim {}
        }
    }

    Row {
        id: row
        anchors.fill: parent

        Repeater {
            model: root.options

            delegate: Item {
                id: segment

                required property var modelData
                required property int index

                readonly property string optionValue: modelData.value ?? modelData
                readonly property string optionLabel: modelData.label ?? modelData
                readonly property bool active: root.value === optionValue

                width: root.segmentWidth
                height: row.height

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 12
                    text: segment.optionLabel
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    color: segment.active ? Colors.on_secondary_container : Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.secondary
                    font.weight: segment.active ? screenTokens.fonts.weightMedium : screenTokens.fonts.weightRegular

                    Behavior on color {
                        CAnim {}
                    }
                }

                StateLayer {
                    radius: height / 2
                    hovered: mouse.containsMouse
                    pressed: mouse.pressed
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(segment.optionValue)
                }
            }
        }
    }
}
