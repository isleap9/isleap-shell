import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Two-row toolbar: navigation, breadcrumb, search and window close on top;
// file actions and view toggles below.
Item {
    id: root

    property bool canBack: false
    property bool canForward: false
    property bool canUp: false
    property bool searching: false
    property string query: ""
    property string placeholder: "Search"
    property string currentPath: "/"
    property int selectionCount: 0
    property bool hasClipboard: false
    property bool clipboardCut: false
    property bool opBusy: false

    signal back
    signal forward
    signal up
    signal refresh
    signal closeRequested
    signal navigatePath(string path)
    signal queryEdited(string text)
    signal copyPathRequested
    signal pathEditClosed
    signal searchUp
    signal searchDown
    signal searchActivate
    signal searchEscape
    signal newFolder
    signal rename
    signal copy
    signal cut
    signal paste
    signal deleteRequested

    implicitHeight: 92

    function focusSearch(): void {
        search.focusSearch();
    }

    function focusSearchEnd(): void {
        search.focusSearch(false);
    }

    function editPath(): void {
        crumbs.beginEdit();
    }

    function cycleSort(): void {
        const order = ["name", "size", "modified"];
        const current = Config.fileManager.sortBy || "name";
        const index = Math.max(0, order.indexOf(current));
        if (Config.fileManager.sortDescending) {
            Config.fileManager.sortBy = order[(index + 1) % order.length];
            Config.fileManager.sortDescending = false;
        } else {
            Config.fileManager.sortDescending = true;
        }
    }

    function sortTooltip(): string {
        const current = Config.fileManager.sortBy || "name";
        const label = current === "size" ? "Size" : current === "modified" ? "Modified" : "Name";
        return "Sort: " + label + (Config.fileManager.sortDescending ? " (descending)" : " (ascending)");
    }

    RowLayout {
        id: navRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 44
        spacing: 2

        FmIconButton {
            icon: "arrow_back"
            tooltip: "Back (Alt+Left)"
            enabled: root.canBack
            onClicked: root.back()
        }
        FmIconButton {
            icon: "arrow_forward"
            tooltip: "Forward (Alt+Right)"
            enabled: root.canForward
            onClicked: root.forward()
        }
        FmIconButton {
            icon: "arrow_upward"
            tooltip: "Up (Backspace)"
            enabled: root.canUp
            onClicked: root.up()
        }
        FmIconButton {
            icon: "refresh"
            tooltip: "Refresh (F5)"
            onClicked: root.refresh()
        }

        FileManagerBreadcrumb {
            id: crumbs
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            Layout.leftMargin: 6
            Layout.rightMargin: 4
            path: root.currentPath
            onNavigate: path => root.navigatePath(path)
            onCopyRequested: root.copyPathRequested()
            onEditClosed: root.pathEditClosed()
        }

        FileManagerSearch {
            id: search
            Layout.preferredWidth: 212
            Layout.preferredHeight: 40
            query: root.query
            placeholder: root.placeholder
            searching: root.searching
            onEdited: text => root.queryEdited(text)
            onSearchUp: root.searchUp()
            onSearchDown: root.searchDown()
            onSearchActivate: root.searchActivate()
            onSearchEscape: root.searchEscape()
        }

        FmIconButton {
            icon: "close"
            tooltip: "Close window (Ctrl+W)"
            onClicked: root.closeRequested()
        }
    }

    RowLayout {
        id: actionRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: navRow.bottom
        anchors.topMargin: 8
        height: 40
        spacing: 2

        readonly property bool hasTarget: root.selectionCount > 0

        FmIconButton {
            icon: "create_new_folder"
            tooltip: "New folder (Ctrl+Shift+N)"
            onClicked: root.newFolder()
        }
        FmIconButton {
            icon: "edit"
            tooltip: "Rename (F2)"
            enabled: root.selectionCount === 1
            onClicked: root.rename()
        }

        Item { Layout.preferredWidth: 6; Layout.preferredHeight: 1 }

        FmIconButton {
            icon: "content_copy"
            tooltip: "Copy (Ctrl+C)"
            enabled: actionRow.hasTarget
            onClicked: root.copy()
        }
        FmIconButton {
            icon: "content_cut"
            tooltip: "Cut (Ctrl+X)"
            enabled: actionRow.hasTarget
            onClicked: root.cut()
        }
        FmIconButton {
            icon: "content_paste"
            tooltip: root.clipboardCut ? "Paste moved items (Ctrl+V)" : "Paste (Ctrl+V)"
            enabled: root.hasClipboard && !root.opBusy
            onClicked: root.paste()
        }
        FmIconButton {
            icon: "delete"
            tooltip: "Move to Trash (Delete)"
            enabled: actionRow.hasTarget && !root.opBusy
            onClicked: root.deleteRequested()
        }

        Item { Layout.fillWidth: true; Layout.fillHeight: true }

        FmIconButton {
            icon: Config.fileManager.showHidden ? "visibility" : "visibility_off"
            tooltip: Config.fileManager.showHidden ? "Hide hidden files (Ctrl+H)" : "Show hidden files (Ctrl+H)"
            active: Config.fileManager.showHidden
            onClicked: Config.fileManager.showHidden = !Config.fileManager.showHidden
        }
        FmIconButton {
            icon: "sort"
            tooltip: root.sortTooltip()
            onClicked: root.cycleSort()
        }
        FmIconButton {
            icon: "view_list"
            tooltip: "List view"
            active: Config.fileManager.view !== "grid"
            onClicked: Config.fileManager.view = "list"
        }
        FmIconButton {
            icon: "grid_view"
            tooltip: "Grid view"
            active: Config.fileManager.view === "grid"
            onClicked: Config.fileManager.view = "grid"
        }
        FmIconButton {
            icon: "view_sidebar"
            tooltip: Config.fileManager.showPreview ? "Hide preview panel" : "Show preview panel"
            active: Config.fileManager.showPreview
            onClicked: Config.fileManager.showPreview = !Config.fileManager.showPreview
        }
    }
}
