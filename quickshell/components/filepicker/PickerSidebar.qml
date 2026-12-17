import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Left places list of the file picker (230px wide, surfaceContainer bg).
Rectangle {
    id: root

    required property var picker

    readonly property var places: ["Home", "Downloads", "Desktop", "Documents", "Music", "Pictures", "Videos"]

    implicitWidth: 230
    color: Colors.surface_container

    function placeIcon(name: string): string {
        switch (name) {
        case "Home":
            return "home";
        case "Downloads":
            return "file_download";
        case "Desktop":
            return "desktop_windows";
        case "Documents":
            return "description";
        case "Music":
            return "music_note";
        case "Pictures":
            return "image";
        case "Videos":
            return "video_library";
        default:
            return "folder";
        }
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 4

        DText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 2
            Layout.bottomMargin: 12
            text: "Files"
            size: 16
            weight: Font.Bold
            color: Colors.on_surface
        }

        Repeater {
            model: root.places

            Rectangle {
                id: place

                required property string modelData
                readonly property bool selected: root.picker.cwd.length > 0
                    && root.picker.cwd[root.picker.cwd.length - 1] === place.modelData

                Layout.fillWidth: true
                implicitHeight: placeInner.implicitHeight + 24
                radius: height / 2
                color: place.selected ? Colors.secondary_container : "transparent"
                antialiasing: true

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.defaultEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.defaultEffectsCurve
                    }
                }

                DashState {
                    anchors.fill: parent
                    radius: height / 2
                    color: place.selected ? Colors.on_secondary_container : Colors.on_surface
                    onClicked: {
                        if (place.modelData === "Home")
                            root.picker.cwd = ["Home"];
                        else
                            root.picker.cwd = ["Home", place.modelData];
                    }
                }

                RowLayout {
                    id: placeInner

                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    anchors.topMargin: 12
                    anchors.bottomMargin: 12
                    spacing: 12

                    DIcon {
                        icon: root.placeIcon(place.modelData)
                        size: 18
                        fill: place.selected ? 1 : 0
                        color: place.selected ? Colors.on_secondary_container : Colors.on_surface

                        Behavior on fill {
                            NumberAnimation {
                                duration: Appearance.anim.defaultEffects
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.anim.defaultEffectsCurve
                            }
                        }
                    }

                    DText {
                        Layout.fillWidth: true
                        text: place.modelData
                        size: 12
                        color: place.selected ? Colors.on_secondary_container : Colors.on_surface
                        elide: Text.ElideRight
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
