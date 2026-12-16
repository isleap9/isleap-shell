import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import qs.components
import qs.config
import qs.services
import "../SettingsDefaults.js" as Defaults

// Wallpaper library: browse images in a folder and apply one with matugen.
ColumnLayout {
    id: root

    spacing: 16

    function baseName(path: string): string {
        const parts = path.split("/");
        const name = parts[parts.length - 1] || path;
        return name.replace(/\.[^.]+$/, "");
    }

    function resetPage(): void {
        Config.appearance.wallpaperDir = "";
        Wallpaper.refreshFolder();
    }

    FolderDialog {
        id: folderDialog
        title: "Choose wallpaper folder"
        currentFolder: Wallpaper.folderUrl
        onAccepted: {
            Config.appearance.wallpaperDir = Wallpaper.toLocalPath(selectedFolder);
            Wallpaper.refreshFolder();
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Wallpaper library"
        subtitle: "Click an image to set it with awww and regenerate the Material palette."

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: Wallpaper.folder
                    color: Colors.on_surface
                    font.family: Appearance.fonts.mono
                    font.pixelSize: 12
                    elide: Text.ElideMiddle
                }

                Text {
                    Layout.fillWidth: true
                    text: Wallpaper.listing
                        ? "Scanning folder…"
                        : Wallpaper.folderImages.length + " image" + (Wallpaper.folderImages.length === 1 ? "" : "s") + " found"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.caption
                }
            }

            PillButton {
                text: "Choose folder"
                icon: "folder_open"
                filled: true
                onClicked: folderDialog.open()
            }

            PillButton {
                text: "Refresh"
                icon: "refresh"
                onClicked: Wallpaper.refreshFolder()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Colors.outline_variant
        }

        Flow {
            Layout.fillWidth: true
            spacing: 12

            Repeater {
                model: Wallpaper.folderImages

                delegate: Item {
                    id: cell

                    required property string modelData
                    readonly property bool current: Wallpaper.wallpaper === modelData

                    width: 196
                    height: 148

                    StyledRect {
                        id: thumb
                        width: parent.width
                        height: 116
                        radius: 18
                        color: Colors.surface_container_highest
                        border.width: cell.current ? 3 : 1
                        border.color: cell.current ? Colors.primary : Colors.outline_variant
                        clip: true

                        Behavior on border.color {
                            ColorAnimation {
                                duration: Appearance.anim.standard
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.anim.standardCurve
                            }
                        }

                        Image {
                            anchors.fill: parent
                            anchors.margins: cell.current ? 2 : 1
                            source: Wallpaper.urlFor(cell.modelData)
                            sourceSize.width: 392
                            sourceSize.height: 232
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                            smooth: true
                        }

                        StyledRect {
                            visible: cell.current
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 8
                            anchors.rightMargin: 8
                            width: 26
                            height: 26
                            radius: 13
                            color: Colors.primary

                            MaterialIcon {
                                anchors.centerIn: parent
                                icon: "check"
                                size: 16
                                color: Colors.on_primary
                            }
                        }

                        StateLayer {
                            radius: 18
                            hovered: mouse.containsMouse
                            pressed: mouse.pressed
                        }

                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Wallpaper.setWallpaper(cell.modelData)
                        }
                    }

                    Text {
                        anchors.top: thumb.bottom
                        anchors.topMargin: 6
                        width: parent.width
                        text: root.baseName(cell.modelData)
                        color: cell.current ? Colors.primary : Colors.on_surface
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.caption
                        font.weight: cell.current ? Appearance.fonts.weightMedium : Appearance.fonts.weightRegular
                        elide: Text.ElideMiddle
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: Wallpaper.folderImages.length === 0
            Layout.topMargin: 24
            Layout.bottomMargin: 24
            spacing: 10

            StyledRect {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                radius: 32
                color: Colors.surface_container_highest

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: "wallpaper"
                    size: 30
                    color: Colors.on_surface_variant
                }
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Wallpaper.listing
                    ? "Scanning for images…"
                    : "No images in this folder"
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: 15
                font.weight: Appearance.fonts.weightMedium
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "Choose a different folder containing PNG, JPEG, WebP, GIF or BMP images."
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.secondary
            }
        }
    }
}
