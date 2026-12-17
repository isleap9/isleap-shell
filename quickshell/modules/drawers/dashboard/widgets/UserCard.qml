import QtQuick
import QtQuick.Effects
import qs.components
import qs.config
import qs.services
import "../common"

// User card on the main dashboard tab: Gem-shaped OS logo, pill/circle avatar
// overlapping it, ClamShell uptime badge, italic window manager chip and two
// small thought-bubble dots, laid out on exact reference paddings.
StyledRect {
    id: root

    property bool paneActive: true

    readonly property bool avatarReady: Profile.avatarUrl.length > 0 && avatarImage.status === Image.Ready

    radius: 28
    color: Colors.surface_container

    FilePicker {
        id: avatarDialog
        title: "Select a profile picture"
        filterLabel: "Image files"
        filters: ["png", "jpg", "jpeg", "webp", "bmp", "gif", "jfif", "avif"]
        onAccepted: path => Profile.setAvatar(path)
    }

    Item {
        id: content

        anchors.fill: parent
        anchors.margins: 16

        M3Shape {
            id: logoShape

            // The Gem logo overlaps the avatar's left edge and must stay on
            // top of it, like in the reference card.
            z: 1
            x: 4
            y: 0
            implicitSize: 30 + 8 * 2
            shape: "Gem"
            color: Colors.primary_container

            ArchIcon {
                anchors.centerIn: parent
                visible: SystemInfo.isArch
                size: 30
                color: Colors.on_primary_container
            }

            DIcon {
                anchors.centerIn: parent
                visible: !SystemInfo.isArch
                icon: "computer"
                size: 20
                color: Colors.on_primary_container
            }
        }

        Item {
            id: pfpContainer

            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: logoShape.right
            anchors.leftMargin: -(20 + 28) / 2
            implicitWidth: height
            width: implicitWidth

            Rectangle {
                id: avatarMask

                anchors.fill: parent
                radius: height / 2
                color: "white"
                visible: false
                layer.enabled: true
            }

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: Colors.surface_container_highest
            }

            Image {
                id: avatarImage

                anchors.fill: parent
                visible: false
                source: Profile.avatarUrl
                sourceSize: Qt.size(Math.max(1, Math.ceil(width * 2)), Math.max(1, Math.ceil(height * 2)))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                smooth: true
            }

            MultiEffect {
                anchors.fill: parent
                visible: root.avatarReady
                source: avatarImage
                maskEnabled: true
                maskSource: avatarMask
                autoPaddingEnabled: false
            }

            DIcon {
                anchors.centerIn: parent
                visible: !root.avatarReady
                icon: "person_add"
                size: 36
                fill: 1
                grade: -2
                color: Colors.on_surface_variant
            }

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: Qt.rgba(Colors.scrim.r, Colors.scrim.g, Colors.scrim.b, root.avatarReady ? 0.4 : 0)
                opacity: pfpMouse.containsMouse ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Appearance.anim.defaultEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.defaultEffectsCurve
                    }
                }

                M3Shape {
                    anchors.centerIn: parent
                    implicitSize: parent.height * 0.7
                    shape: "Diamond"
                    color: Colors.primary
                    scale: pfpMouse.pressed ? 0.9 : (pfpMouse.containsMouse ? 1 : 0.7)

                    Behavior on scale {
                        NumberAnimation {
                            duration: Appearance.anim.fastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.fastSpatialCurve
                        }
                    }

                    DIcon {
                        anchors.centerIn: parent
                        icon: "person_edit"
                        size: 24
                        color: Colors.on_primary
                    }
                }
            }

            MouseArea {
                id: pfpMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: avatarDialog.open()
            }
        }

        M3Shape {
            id: uptimeShape

            anchors.bottom: parent.bottom
            anchors.bottomMargin: -8
            anchors.left: pfpContainer.right
            anchors.leftMargin: -32
            implicitSize: 30 + 8 * 2
            shape: "ClamShell"
            color: Colors.tertiary_container

            DIcon {
                anchors.centerIn: parent
                icon: "clock_arrow_up"
                size: 18
                color: Colors.on_tertiary_container
            }
        }

        DText {
            anchors.left: uptimeShape.right
            anchors.leftMargin: 8
            anchors.verticalCenter: uptimeShape.verticalCenter
            anchors.verticalCenterOffset: Math.round(font.pointSize * 0.1)
            text: "up " + SystemInfo.uptimeShort
            size: 12
            color: Colors.on_surface
            elide: Text.ElideRight
            width: content.width - x - 28
        }

        Rectangle {
            id: wmContainer

            anchors.left: bubble2.left
            anchors.leftMargin: -12
            y: 4
            radius: 20
            color: Colors.secondary_container
            implicitWidth: wmLabel.implicitWidth + 24
            implicitHeight: wmLabel.implicitHeight + 16

            Row {
                id: wmLabel

                anchors.centerIn: parent
                spacing: 4

                DIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "select_window"
                    size: 12
                    color: Colors.on_secondary_container
                }

                DText {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: Math.round(font.pointSize * 0.1)
                    text: "Hyprland..."
                    size: 12
                    italic: true
                    color: Colors.on_secondary_container
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, content.width - wmContainer.x - 24 - 16 - 4 - 32)
                }
            }
        }

        Item {
            id: bubble1

            anchors.left: pfpContainer.right
            anchors.leftMargin: 8
            anchors.top: bubble2.bottom
            anchors.topMargin: -4
            implicitWidth: 10
            implicitHeight: 10

            Rectangle {
                anchors.fill: parent
                radius: 5
                color: Colors.secondary_container
            }
        }

        Item {
            id: bubble2

            anchors.left: bubble1.right
            anchors.leftMargin: 4
            anchors.verticalCenter: wmContainer.bottom
            implicitWidth: 15
            implicitHeight: 15

            Rectangle {
                anchors.fill: parent
                radius: 7.5
                color: Colors.secondary_container
            }
        }
    }
}
