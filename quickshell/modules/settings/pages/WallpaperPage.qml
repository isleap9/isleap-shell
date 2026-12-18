import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../../../services/WallpaperTransition.js" as WallpaperTransition
import "../SettingsDefaults.js" as Defaults

// Wallpaper management: current wallpaper, library, in-shell rendering and
// transition choice. Applying also drives the CLI scheme engine.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function baseName(path: string): string {
        const parts = path.split("/");
        const name = parts[parts.length - 1] || path;
        return name.replace(/\.[^.]+$/, "");
    }

    function resetPage(): void {
        Config.batchUpdate(() => {
            Config.appearance.wallpaperDir = "";
            Config.background.wallpaperEnabled = Defaults.background.wallpaperEnabled;
            Config.background.wallpaperTransition = Defaults.background.wallpaperTransition;
        });
        Wallpaper.refreshFolder();
    }

    FilePicker {
        id: folderDialog
        title: "Choose wallpaper folder"
        folderMode: true
        filterLabel: "Folder"
        onAccepted: path => {
            Config.appearance.wallpaperDir = path;
            Wallpaper.refreshFolder();
        }
    }

    FilePicker {
        id: wallpaperDialog
        title: "Choose a wallpaper"
        filterLabel: "Image files"
        filters: ["png", "jpg", "jpeg", "webp", "bmp", "gif", "jfif", "avif"]
        onAccepted: path => Wallpaper.setWallpaper(path)
    }

    Card {
        Layout.fillWidth: true
        title: "Current wallpaper"
        subtitle: "Rendered by the shell with transitions; the isleap CLI then regenerates the palette and enabled app themes."

        RowLayout {
            Layout.fillWidth: true
            spacing: 18

            StyledRect {
                Layout.preferredWidth: 168
                Layout.preferredHeight: 102
                radius: 18
                color: Colors.surface_container_highest
                clip: true

                Image {
                    anchors.fill: parent
                    anchors.margins: 1
                    visible: Wallpaper.wallpaper.length > 0
                    source: Wallpaper.sourceUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: Wallpaper.wallpaper.length === 0
                    icon: "wallpaper"
                    size: 34
                    color: Colors.outline
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    text: Wallpaper.fileName.length > 0 ? Wallpaper.fileName : "No wallpaper selected"
                    color: Colors.on_surface
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 16
                    font.weight: screenTokens.fonts.weightMedium
                    elide: Text.ElideMiddle
                }

                Text {
                    Layout.fillWidth: true
                    text: Wallpaper.wallpaper.length > 0
                        ? Wallpaper.wallpaper
                        : "Choose an image to generate a palette from it."
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                    elide: Text.ElideMiddle
                }

                Text {
                    Layout.fillWidth: true
                    visible: Wallpaper.busy
                    text: "Generating palette…"
                    color: Colors.primary
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                }

                RowLayout {
                    Layout.topMargin: 8
                    spacing: 8

                    PillButton {
                        text: "Choose wallpaper"
                        icon: "image"
                        filled: true
                        onClicked: wallpaperDialog.open()
                    }

                    PillButton {
                        text: "Regenerate"
                        icon: "refresh"
                        interactive: Wallpaper.wallpaper.length > 0
                        onClicked: Wallpaper.regenerate()
                    }
                }
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Rendering"
        subtitle: "The shell renders wallpapers with transitions. Disable in-shell rendering to fall back to awww for still images and the legacy video window."

        SettingRow {
            Layout.fillWidth: true
            label: "In-shell wallpaper"
            description: "Render static, video and GIF wallpapers inside the shell with transitions."

            M3Switch {
                checked: Config.background.wallpaperEnabled
                onToggled: checked => Config.background.wallpaperEnabled = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Transition"
            description: "Animation used when the wallpaper changes. Unsupported names fall back to Crossfade."

            SettingDropdown {
                implicitWidth: 180
                options: WallpaperTransition.options
                current: WallpaperTransition.normalize(Config.background.wallpaperTransition)
                onSelected: value => Config.background.wallpaperTransition = value
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Wallpaper library"
        subtitle: "Click an image to set the shell wallpaper and regenerate the active scheme palette."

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
                    font.family: screenTokens.fonts.mono
                    font.pixelSize: 12
                    elide: Text.ElideMiddle
                }

                Text {
                    Layout.fillWidth: true
                    text: Wallpaper.listing
                        ? "Scanning folder…"
                        : Wallpaper.folderImages.length + " image" + (Wallpaper.folderImages.length === 1 ? "" : "s") + " found"
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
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
                            CAnim {}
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
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.caption
                        font.weight: cell.current ? screenTokens.fonts.weightMedium : screenTokens.fonts.weightRegular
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
                font.family: screenTokens.fonts.ui
                font.pixelSize: 15
                font.weight: screenTokens.fonts.weightMedium
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "Choose a different folder containing PNG, JPEG, WebP, GIF or BMP images."
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.secondary
            }
        }
    }
}
