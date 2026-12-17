import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.config
import qs.services

// Thumbnail grid of the file picker: 103px cards, 79px previews, wrapped name
// on selection, keyboard navigation, double-click to enter folders, empty
// folder state and a selected-item pill in the bottom-right corner.
Item {
    id: root

    required property var picker

    readonly property var currentEntry: view.currentItem ? view.currentItem.modelData : null
    readonly property bool selectionValid: {
        const entry = root.currentEntry;
        if (!entry || entry.isDir)
            return false;
        const filters = root.picker.filters ?? [];
        return filters.includes("*") || filters.some(filter => String(filter).toLowerCase() === String(entry.suffix).toLowerCase());
    }

    function focusGrid(): void {
        view.forceActiveFocus();
    }

    function folderIcon(name: string, atHome: bool): string {
        if (atHome) {
            switch (name) {
            case "Downloads":
                return "folder-download";
            case "Desktop":
                return "folder-desktop";
            case "Documents":
                return "folder-documents";
            case "Music":
                return "folder-music";
            case "Pictures":
                return "folder-pictures";
            case "Videos":
                return "folder-videos";
            case "Public":
                return "folder-publicshare";
            case "Templates":
                return "folder-templates";
            }
        }
        return "inode-directory";
    }

    function openEntry(entry): void {
        if (!entry)
            return;
        if (entry.isDir) {
            const next = root.picker.cwd.slice();
            next.push(entry.name);
            root.picker.cwd = next;
        } else if (root.selectionValid) {
            root.picker.acceptCurrent();
        }
    }

    Connections {
        target: root.picker

        function onEntriesChanged() {
            view.currentIndex = -1;
            view.contentY = 0;
            if (root.picker.visible)
                Qt.callLater(() => view.forceActiveFocus());
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Colors.surface_container
    }

    GridView {
        id: view

        anchors.fill: parent
        anchors.margins: 16
        cellWidth: 103 + 8
        cellHeight: 144
        clip: true
        focus: true
        currentIndex: -1
        boundsBehavior: Flickable.StopAtBounds
        model: root.picker.entries

        Keys.onEscapePressed: event => {
            if (view.currentIndex >= 0)
                view.currentIndex = -1;
            else
                root.picker.rejectDialog();
            event.accepted = true;
        }
        Keys.onReturnPressed: event => {
            root.openEntry(root.currentEntry);
            event.accepted = true;
        }
        Keys.onEnterPressed: event => {
            root.openEntry(root.currentEntry);
            event.accepted = true;
        }

        delegate: Item {
            id: entry

            required property int index
            required property var modelData
            readonly property bool selected: GridView.isCurrentItem

            width: 103
            height: entry.selected ? (79 + 8 + nameText.implicitHeight + 36) : 127
            clip: true

            Rectangle {
                anchors.fill: parent
                radius: 16
                color: entry.selected ? Colors.surface_container_highest : "transparent"
                antialiasing: true

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.defaultEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.defaultEffectsCurve
                    }
                }
            }

            DashState {
                anchors.fill: parent
                radius: 16
                color: Colors.on_surface
                onClicked: {
                    view.currentIndex = entry.index;
                    view.forceActiveFocus();
                }
                onDoubleClicked: root.openEntry(entry.modelData)
            }

            Item {
                id: iconBox

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 12
                width: 79
                height: 79

                DIcon {
                    anchors.centerIn: parent
                    visible: preview.status !== Image.Ready
                    icon: entry.modelData.isDir ? "folder" : (entry.modelData.isImage ? "image" : "draft")
                    size: entry.modelData.isDir ? 36 : 28
                    color: Colors.on_surface_variant
                    opacity: entry.modelData.isDir ? 0.85 : 0.55
                }

                Image {
                    id: preview

                    anchors.fill: parent
                    asynchronous: true
                    cache: false
                    smooth: true
                    mipmap: true
                    fillMode: Image.PreserveAspectFit
                    sourceSize: Qt.size(158, 158)
                    source: entry.modelData.isDir
                        ? Quickshell.iconPath(root.folderIcon(entry.modelData.name, root.picker.cwd.length === 1), "inode-directory")
                        : (entry.modelData.isImage
                            ? "file://" + encodeURI(entry.modelData.path)
                            : Quickshell.iconPath("application-x-zerosize", "text-x-generic"))
                }
            }

            DText {
                id: nameText

                anchors.top: iconBox.bottom
                anchors.topMargin: 8
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 12
                anchors.rightMargin: 12

                horizontalAlignment: Text.AlignHCenter
                text: entry.modelData.name
                size: 12
                color: Colors.on_surface
                elide: entry.selected ? Text.ElideNone : Text.ElideRight
                wrapMode: entry.selected ? Text.WrapAtWordBoundaryOrAnywhere : Text.NoWrap
                maximumLineCount: entry.selected ? 4 : 1
            }
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        visible: root.picker.entries.length === 0 && !root.picker.loading
        spacing: 8

        DIcon {
            Layout.alignment: Qt.AlignHCenter
            icon: "scan_delete"
            size: 36 * 2
            weight: 500
            color: Colors.outline
        }

        DText {
            Layout.alignment: Qt.AlignHCenter
            text: "This folder is empty"
            size: 16
            weight: Font.Medium
            color: Colors.outline
        }
    }

    Rectangle {
        visible: view.currentItem !== null
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 4
        implicitWidth: selectedLabel.implicitWidth + 24
        implicitHeight: selectedLabel.implicitHeight + 24
        radius: 12
        bottomRightRadius: 4
        color: Colors.surface_container_highest

        DText {
            id: selectedLabel

            anchors.centerIn: parent
            text: root.currentEntry ? "\"" + root.currentEntry.name + "\" selected" : ""
            size: 12
            color: Colors.on_surface
        }
    }
}
