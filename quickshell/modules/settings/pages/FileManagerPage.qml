import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// File manager settings: start folder, default view, hidden files, preview
// panel, sorting and shortcuts. All values are the same Config.fileManager
// keys the file manager windows and toolbar read live.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    function resetPage(): void {
        Config.batchUpdate(() => {
            Config.fileManager.startDir = Defaults.fileManager.startDir;
            Config.fileManager.view = Defaults.fileManager.view;
            Config.fileManager.showHidden = Defaults.fileManager.showHidden;
            Config.fileManager.showPreview = Defaults.fileManager.showPreview;
            Config.fileManager.sortBy = Defaults.fileManager.sortBy;
            Config.fileManager.sortDescending = Defaults.fileManager.sortDescending;
        });
    }

    FilePicker {
        id: folderDialog
        title: "Choose start folder"
        folderMode: true
        filterLabel: "Folder"
        onAccepted: path => Config.fileManager.startDir = path
    }

    Card {
        Layout.fillWidth: true
        title: "Startup and view"
        subtitle: "Defaults for the file manager. View, hidden files and preview apply to open windows immediately."

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: FileManager.expandPath(Config.fileManager.startDir || "~")
                    color: Colors.on_surface
                    font.family: screenTokens.fonts.mono
                    font.pixelSize: 12
                    elide: Text.ElideMiddle
                }

                Text {
                    Layout.fillWidth: true
                    text: "Start folder for new windows. Open windows keep their current folder."
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                    elide: Text.ElideRight
                }
            }

            PillButton {
                text: "Choose folder"
                icon: "folder_open"
                filled: true
                onClicked: folderDialog.open()
            }

            PillButton {
                text: "Home"
                icon: "home"
                onClicked: Config.fileManager.startDir = Defaults.fileManager.startDir
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Default view"
            description: "List shows rows with details; Grid shows thumbnail cards. The toolbar switches the same setting."

            Segmented {
                segmentWidth: 84
                options: [
                    { value: "list", label: "List" },
                    { value: "grid", label: "Grid" }
                ]
                value: Config.fileManager.view
                onSelected: value => Config.fileManager.view = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Show hidden files"
            description: "Include dotfiles and hidden folders in listings. The toolbar eye button toggles this too."

            M3Switch {
                checked: Config.fileManager.showHidden
                onToggled: checked => Config.fileManager.showHidden = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Preview panel"
            description: "Show the details and quick-look panel on the right for the selected file."

            M3Switch {
                checked: Config.fileManager.showPreview
                onToggled: checked => Config.fileManager.showPreview = checked
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Sorting"
        subtitle: "Applies to every open file manager window. Folders always stay above files."

        SettingRow {
            Layout.fillWidth: true
            label: "Sort by"
            description: "Field used to order files within a folder."

            SettingDropdown {
                implicitWidth: 150
                options: [
                    { value: "name", label: "Name" },
                    { value: "size", label: "Size" },
                    { value: "modified", label: "Modified" }
                ]
                current: Config.fileManager.sortBy
                onSelected: value => Config.fileManager.sortBy = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Descending order"
            description: "Sort Z to A, largest first or newest first. Folders still come first."

            M3Switch {
                checked: Config.fileManager.sortDescending
                onToggled: checked => Config.fileManager.sortDescending = checked
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Shortcuts"
        subtitle: "Keyboard shortcuts inside a file manager window."

        Column {
            id: shortcutList
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: [
                    ["SUPER + E", "Open a new window"],
                    ["Mouse drag", "Rubber-band select multiple items (Ctrl adds)"],
                    ["Ctrl / Shift + click", "Toggle or range-select items"],
                    ["Ctrl+F", "Search the current folder"],
                    ["Ctrl+L", "Edit / copy path inline in the top bar"],
                    ["F2", "Rename the selection"],
                    ["Ctrl+Shift+N", "New folder"],
                    ["Ctrl+C / Ctrl+X / Ctrl+V", "Copy, cut and paste"],
                    ["Delete", "Move to Trash (permanent inside Trash)"],
                    ["Shift+Delete", "Delete permanently"],
                    ["Backspace", "Go up one folder"],
                    ["Alt+Left / Alt+Right", "Back / forward"],
                    ["Ctrl+A / Ctrl+I", "Select all / invert selection"],
                    ["F5", "Refresh"],
                    ["Ctrl+H", "Toggle hidden files"],
                    ["Right click", "Context menu for items or folder"],
                    ["Ctrl+N / Ctrl+W", "New window / close window"]
                ]

                delegate: Item {
                    required property var modelData

                    width: shortcutList.width
                    height: 20

                    Text {
                        width: 210
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData[0]
                        color: Colors.on_surface
                        font.family: screenTokens.fonts.mono
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }

                    Text {
                        x: 220
                        width: parent.width - 220
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData[1]
                        color: Colors.on_surface_variant
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.caption
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
