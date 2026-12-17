import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Right-click context menu drawn in the window overlay. Items are plain
// objects: { id, label, icon, shortcut, enabled, danger, checked, separator }.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property bool open: false
    property var items: []
    property real atX: 0
    property real atY: 0

    signal triggered(string id)
    signal dismissed

    anchors.fill: parent
    visible: opacity > 0.01 && root.open
    enabled: root.open
    opacity: root.open ? 1 : 0
    z: 3700

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    // Clicking anywhere outside the menu dismisses it.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: root.dismissed()
        onWheel: wheel => {
            wheel.accepted = true;
        }
    }

    StyledRect {
        id: card

        readonly property real margin: 8

        width: 264
        height: Math.min(listColumn.implicitHeight + 12, root.height - margin * 2)
        x: Math.max(margin, Math.min(root.atX, root.width - width - margin))
        y: Math.max(margin, Math.min(root.atY, root.height - height - margin))
        radius: 16
        color: Colors.surface_container_high
        border.width: 1
        border.color: Colors.outline_variant

        // Swallow presses inside the menu so the scrim does not dismiss it.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onWheel: wheel => {
                wheel.accepted = true;
            }
        }

        Flickable {
            anchors.fill: parent
            anchors.margins: 6
            clip: true
            contentWidth: width
            contentHeight: listColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            interactive: contentHeight > height

            Column {
                id: listColumn

                width: parent.width

                Repeater {
                    model: root.items

                    delegate: Item {
                        id: entry

                        required property var modelData

                        readonly property bool isSeparator: modelData.separator === true
                        readonly property bool disabled: modelData.enabled === false

                        width: listColumn.width
                        height: entry.isSeparator ? 9 : 34

                        Rectangle {
                            visible: entry.isSeparator
                            anchors.verticalCenter: parent.verticalCenter
                            x: 8
                            width: parent.width - 16
                            height: 1
                            color: Colors.outline_variant
                            opacity: 0.6
                        }

                        Item {
                            visible: !entry.isSeparator
                            anchors.fill: parent
                            opacity: entry.disabled ? 0.35 : 1

                            StyledRect {
                                anchors.fill: parent
                                anchors.leftMargin: 2
                                anchors.rightMargin: 2
                                radius: 10
                                color: rowMouse.containsMouse && !entry.disabled
                                    ? (entry.modelData.danger ? Colors.error_container : Colors.secondary_container)
                                    : "transparent"

                                Behavior on color {
                                    CAnim {}
                                }
                            }

                            MaterialIcon {
                                x: 10
                                anchors.verticalCenter: parent.verticalCenter
                                visible: (entry.modelData.icon ?? "").length > 0
                                icon: entry.modelData.icon ?? ""
                                size: 18
                                color: entry.modelData.danger ? Colors.error : Colors.on_surface_variant
                            }

                            Text {
                                x: 38
                                width: parent.width - 38 - 74
                                anchors.verticalCenter: parent.verticalCenter
                                text: entry.modelData.label ?? ""
                                elide: Text.ElideRight
                                color: entry.modelData.danger ? Colors.error : Colors.on_surface
                                font.family: screenTokens.fonts.ui
                                font.pixelSize: screenTokens.fonts.secondary
                            }

                            MaterialIcon {
                                visible: entry.modelData.checked === true
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "check"
                                size: 16
                                color: Colors.primary
                            }

                            Text {
                                visible: entry.modelData.checked !== true && (entry.modelData.shortcut ?? "").length > 0
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: entry.modelData.shortcut ?? ""
                                color: Colors.on_surface_variant
                                font.family: screenTokens.fonts.ui
                                font.pixelSize: 11
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: !entry.disabled
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.triggered(entry.modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
