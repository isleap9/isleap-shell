import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Cross-page settings search results shown in the navigation column.
ColumnLayout {
    id: root

    property var results: []
    property var pages: []

    signal resultSelected(string pageId)

    spacing: 4

    function metaFor(pageId: string): var {
        for (let i = 0; i < pages.length; i++) {
            if (pages[i].id === pageId)
                return pages[i];
        }
        return { title: pageId, icon: "settings" };
    }

    Repeater {
        model: root.results

        delegate: Item {
            id: resultRow

            required property var modelData
            readonly property var meta: root.metaFor(resultRow.modelData.page)

            Layout.fillWidth: true
            implicitWidth: 220
            implicitHeight: 56

            StyledRect {
                anchors.fill: parent
                radius: 16
                color: resultMouse.containsMouse ? Colors.surface_container_high : "transparent"

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.hover
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.standardCurve
                    }
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                spacing: 10

                StyledRect {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    Layout.alignment: Qt.AlignVCenter
                    radius: 16
                    color: Colors.surface_container_highest

                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: resultRow.meta.icon
                        size: 17
                        color: Colors.on_surface_variant
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: resultRow.modelData.title
                        color: Colors.on_surface
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.secondary
                        font.weight: Appearance.fonts.weightMedium
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: resultRow.meta.title + " · " + resultRow.modelData.description
                        color: Colors.on_surface_variant
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }
            }

            StateLayer {
                radius: 16
                hovered: resultMouse.containsMouse
                pressed: resultMouse.pressed
            }

            MouseArea {
                id: resultMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.resultSelected(resultRow.modelData.page)
            }
        }
    }

    Text {
        visible: root.results.length === 0
        Layout.fillWidth: true
        topPadding: 16
        leftPadding: 8
        wrapMode: Text.WordWrap
        text: "No settings match"
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.secondary
    }
}
