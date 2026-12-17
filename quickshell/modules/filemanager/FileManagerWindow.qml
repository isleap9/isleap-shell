import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "FmFormat.js" as Fmt

// One floating file manager window. Created per entry in FileManager.windows
// (Variants in shell.qml), so SUPER + E can open as many windows as wanted.
FloatingWindow {
    id: win
    readonly property var screenTokens: Appearance.forScreen(win.screen && win.screen.name ? win.screen.name : "")

    required property var modelData
    readonly property int windowKey: modelData.key

    visible: true
    title: "Files — " + (ctrl.folderName || "Files")
    color: "transparent"
    surfaceFormat.opaque: false
    implicitWidth: 1180
    implicitHeight: 760
    minimumSize: Qt.size(860, 560)

    property int cursor: 0
    property int anchorIndex: 0
    property var selection: []
    property string cursorPath: ""
    property var dialog: null
    property string snackText: ""
    property bool snackError: false
    property bool snackShown: false
    property bool menuOpen: false
    property real menuX: 0
    property real menuY: 0
    property var menuItems: []
    property int menuIndex: -1

    readonly property int selectionCount: win.selection.length
    readonly property var focusedEntry: ctrl.items[win.cursor] !== undefined ? ctrl.items[win.cursor] : null
    readonly property var selectedEntries: ctrl.items.filter(entry => win.selection.indexOf(entry.path) !== -1)
    readonly property var previewEntry: {
        if (win.selection.length !== 1)
            return null;
        return win.selectedEntries.length > 0 ? win.selectedEntries[0] : null;
    }
    readonly property real selectedSize: {
        let total = 0;
        for (let i = 0; i < win.selectedEntries.length; i++)
            total += Number(win.selectedEntries[i].size) || 0;
        return total;
    }

    onClosed: FileManager.closeWindow(win.windowKey)

    Component.onCompleted: Qt.callLater(() => rootItem.forceActiveFocus())

    // ---- Selection & navigation --------------------------------------------
    function targetPaths(): var {
        return win.selection.slice();
    }

    function handleItemClick(index: int, modifiers: int): void {
        rootItem.forceActiveFocus();
        if (index < 0) {
            if ((modifiers & (Qt.ControlModifier | Qt.ShiftModifier)) === 0)
                win.selection = [];
            return;
        }
        const items = ctrl.items;
        const entry = items[index];
        if (!entry)
            return;
        if ((modifiers & Qt.ControlModifier) !== 0) {
            const next = win.selection.slice();
            const at = next.indexOf(entry.path);
            if (at === -1)
                next.push(entry.path);
            else
                next.splice(at, 1);
            win.selection = next;
            win.cursor = index;
            win.cursorPath = entry.path;
            win.anchorIndex = index;
            return;
        }
        if ((modifiers & Qt.ShiftModifier) !== 0 && items.length > 0) {
            const anchor = Math.max(0, Math.min(items.length - 1, win.anchorIndex));
            const start = Math.min(anchor, index);
            const end = Math.max(anchor, index);
            const next = [];
            for (let i = start; i <= end; i++)
                next.push(items[i].path);
            win.selection = next;
            win.cursor = index;
            win.cursorPath = entry.path;
            return;
        }
        win.cursor = index;
        win.cursorPath = entry.path;
        win.anchorIndex = index;
        win.selection = [entry.path];
    }

    // Called continuously while a rubber-band marquee is dragged.
    function handleMarquee(paths): void {
        rootItem.forceActiveFocus();
        win.selection = paths;
        if (paths.length === 0)
            return;
        const last = paths[paths.length - 1];
        const lastIndex = ctrl.items.findIndex(entry => entry.path === last);
        if (lastIndex >= 0) {
            win.cursor = lastIndex;
            win.cursorPath = last;
        }
        const firstIndex = ctrl.items.findIndex(entry => entry.path === paths[0]);
        if (firstIndex >= 0)
            win.anchorIndex = firstIndex;
    }

    function activateIndex(index: int): void {
        const entry = ctrl.items[index];
        if (!entry)
            return;
        if (entry.isDir) {
            win.navigateTo(entry.path);
            return;
        }
        if (entry.broken) {
            win.showSnack("\"" + entry.name + "\" is a broken symbolic link.", true);
            return;
        }
        ctrl.openPath(entry.path);
    }

    function moveCursorTo(index: int, extend: bool): void {
        const items = ctrl.items;
        if (items.length === 0)
            return;
        const next = Math.max(0, Math.min(items.length - 1, index));
        if (extend && win.selection.length > 0) {
            const anchor = Math.max(0, Math.min(items.length - 1, win.anchorIndex));
            const start = Math.min(anchor, next);
            const end = Math.max(anchor, next);
            const paths = [];
            for (let i = start; i <= end; i++)
                paths.push(items[i].path);
            win.selection = paths;
        } else {
            win.selection = [items[next].path];
            win.anchorIndex = next;
        }
        win.cursor = next;
        win.cursorPath = items[next].path;
    }

    function navigateTo(path: string): void {
        ctrl.navigate(path);
        rootItem.forceActiveFocus();
    }

    function openContaining(path: string): void {
        ctrl.navigate(Fmt.dirname(path), path);
        rootItem.forceActiveFocus();
    }

    function goBack(): void {
        if (ctrl.canBack) {
            ctrl.goBack();
            rootItem.forceActiveFocus();
        }
    }

    function goForward(): void {
        if (ctrl.canForward) {
            ctrl.goForward();
            rootItem.forceActiveFocus();
        }
    }

    function goUp(): void {
        if (ctrl.canUp) {
            ctrl.goUp();
            rootItem.forceActiveFocus();
        }
    }

    function refresh(): void {
        ctrl.pendingSelect = win.cursorPath;
        ctrl.refresh();
    }

    function handleSort(field: string): void {
        if (Config.fileManager.sortBy === field) {
            Config.fileManager.sortDescending = !Config.fileManager.sortDescending;
        } else {
            Config.fileManager.sortBy = field;
            Config.fileManager.sortDescending = false;
        }
    }

    function applyPendingSelection(): void {
        const wanted = ctrl.pendingSelect;
        ctrl.pendingSelect = "";
        const items = ctrl.items;
        if (items.length === 0) {
            win.cursor = 0;
            win.anchorIndex = 0;
            win.selection = [];
            win.cursorPath = "";
            return;
        }
        let index = -1;
        if (wanted.length > 0)
            index = items.findIndex(entry => entry.path === wanted);
        if (index < 0)
            index = Math.max(0, Math.min(items.length - 1, win.cursor));
        win.cursor = index;
        win.anchorIndex = index;
        win.selection = [items[index].path];
        win.cursorPath = items[index].path;
    }

    function syncItems(): void {
        const items = ctrl.items;
        if (items.length === 0) {
            win.cursor = 0;
            win.anchorIndex = 0;
            win.selection = [];
            win.cursorPath = "";
            return;
        }
        let index = -1;
        if (win.cursorPath.length > 0)
            index = items.findIndex(entry => entry.path === win.cursorPath);
        if (index < 0)
            index = Math.max(0, Math.min(items.length - 1, win.cursor));
        const valid = win.selection.filter(path => items.some(entry => entry.path === path));
        win.cursor = index;
        win.anchorIndex = Math.max(0, Math.min(items.length - 1, win.anchorIndex));
        win.selection = valid;
        if (win.selection.length === 0)
            win.selection = [items[index].path];
        win.cursorPath = items[index].path;
    }

    // ---- Search & dialogs --------------------------------------------------
    function handleSearchEscape(): void {
        if (ctrl.query.length > 0) {
            ctrl.query = "";
            return;
        }
        rootItem.forceActiveFocus();
    }

    function handleEscape(): void {
        if (ctrl.query.length > 0) {
            ctrl.query = "";
            return;
        }
        if (win.selection.length > 1) {
            const entry = win.focusedEntry;
            win.selection = entry ? [entry.path] : [];
            win.anchorIndex = win.cursor;
            return;
        }
        if (win.selection.length > 0) {
            win.selection = [];
            return;
        }
        FileManager.closeWindow(win.windowKey);
    }

    function openDialog(spec): void {
        win.dialog = spec;
    }

    function cancelDialog(): void {
        win.dialog = null;
        rootItem.forceActiveFocus();
    }

    function setDialogError(message: string): void {
        if (win.dialog)
            win.dialog = Object.assign({}, win.dialog, { error: message });
    }

    function requestNewFolder(): void {
        win.openDialog({
            action: "mkdir",
            title: "New folder",
            message: "Create a folder in " + (ctrl.folderName || "this folder") + ".",
            input: true,
            value: "New folder",
            confirmLabel: "Create"
        });
    }

    function requestRename(): void {
        const targets = win.targetPaths();
        if (targets.length !== 1) {
            if (targets.length > 1)
                win.showSnack("Select a single item to rename.", true);
            return;
        }
        let entry = null;
        for (let i = 0; i < ctrl.items.length; i++) {
            if (ctrl.items[i].path === targets[0]) {
                entry = ctrl.items[i];
                break;
            }
        }
        if (!entry)
            return;
        win.openDialog({
            action: "rename",
            title: "Rename",
            message: entry.name,
            input: true,
            value: entry.name,
            target: entry.path,
            confirmLabel: "Rename"
        });
    }

    function openLocationDialog(): void {
        win.openDialog({
            action: "location",
            title: "Go to folder",
            message: "Enter a folder path, or a file path to select it. Use ~ for your home folder.",
            input: true,
            value: ctrl.currentPath,
            confirmLabel: "Go"
        });
    }

    function requestDelete(permanent: bool): void {
        const paths = win.targetPaths();
        if (paths.length === 0)
            return;
        if (permanent || ctrl.inTrash) {
            const message = paths.length === 1
                ? "\"" + Fmt.basename(paths[0]) + "\" will be permanently deleted. This cannot be undone."
                : Fmt.itemCount(paths.length) + " will be permanently deleted. This cannot be undone.";
            win.openDialog({
                action: "delete",
                title: "Delete permanently?",
                message: message,
                danger: true,
                paths: paths,
                confirmLabel: "Delete"
            });
            return;
        }
        ctrl.trash(paths, res => {
            const done = res.done || [];
            const errors = res.errors || [];
            if (done.length > 0)
                ctrl.refresh();
            if (errors.length > 0)
                win.showSnack(errors[0], true);
            else if (done.length > 0)
                win.showSnack("Moved " + Fmt.itemCount(done.length) + " to Trash", false);
        });
    }

    function propertiesText(entries): string {
        const lines = [];
        if (entries.length === 1) {
            const entry = entries[0];
            lines.push("Name: " + entry.name);
            lines.push("Type: " + Fmt.kindLabel(entry.kind, entry.isDir) + (entry.isSymlink ? " (symbolic link)" : ""));
            if (!entry.isDir)
                lines.push("Size: " + Fmt.formatSize(entry.size));
            lines.push("Modified: " + Fmt.formatDate(entry.mtime));
            lines.push("Permissions: " + entry.mode);
            if (entry.mime)
                lines.push("MIME type: " + entry.mime);
            if (entry.isSymlink && entry.linkTarget)
                lines.push("Link target: " + entry.linkTarget);
            lines.push("Location: " + Fmt.dirname(entry.path));
        } else {
            let total = 0;
            for (let i = 0; i < entries.length; i++)
                total += Number(entries[i].size) || 0;
            lines.push(Fmt.itemCount(entries.length) + " selected");
            lines.push("Total size: " + Fmt.formatSize(total));
            lines.push("Location: " + ctrl.currentPath);
        }
        return lines.join("\n");
    }

    function requestNewFile(): void {
        win.openDialog({
            action: "newfile",
            title: "New file",
            message: "Create an empty file in " + (ctrl.folderName || "this folder") + ".",
            input: true,
            value: "New file.txt",
            confirmLabel: "Create"
        });
    }

    function requestProperties(): void {
        const entries = win.selectedEntries;
        if (entries.length === 0)
            return;
        win.openDialog({
            action: "info",
            title: "Properties",
            message: win.propertiesText(entries),
            confirmLabel: "Close",
            cancelLabel: ""
        });
    }

    function requestEmptyTrash(): void {
        win.openDialog({
            action: "emptyTrash",
            title: "Empty Trash?",
            message: "All items in the Trash will be permanently deleted. This cannot be undone.",
            danger: true,
            confirmLabel: "Empty Trash"
        });
    }

    function confirmDialog(value: string): void {
        const current = win.dialog;
        if (!current)
            return;
        const text = String(value ?? "").trim();
        if (current.action === "mkdir") {
            if (text.length === 0) {
                win.setDialogError("Enter a folder name.");
                return;
            }
            ctrl.makeFolder(text, res => {
                if (!res.ok) {
                    win.setDialogError(res.error || "Could not create the folder.");
                    return;
                }
                win.dialog = null;
                if (ctrl.searchMode)
                    ctrl.query = "";
                ctrl.pendingSelect = res.path;
                ctrl.refresh();
                win.showSnack("Created \"" + text + "\"", false);
                rootItem.forceActiveFocus();
            });
            return;
        }
        if (current.action === "newfile") {
            if (text.length === 0) {
                win.setDialogError("Enter a file name.");
                return;
            }
            ctrl.enqueueOp("newfile", [ctrl.currentPath, text], res => {
                if (!res.ok) {
                    win.setDialogError(res.error || "Could not create the file.");
                    return;
                }
                win.dialog = null;
                if (ctrl.searchMode)
                    ctrl.query = "";
                ctrl.pendingSelect = res.path;
                ctrl.refresh();
                win.showSnack("Created \"" + text + "\"", false);
                rootItem.forceActiveFocus();
            });
            return;
        }
        if (current.action === "rename") {
            if (text.length === 0) {
                win.setDialogError("Enter a name.");
                return;
            }
            ctrl.rename(current.target, text, res => {
                if (!res.ok) {
                    win.setDialogError(res.error || "Could not rename the item.");
                    return;
                }
                win.dialog = null;
                if (ctrl.searchMode)
                    ctrl.query = "";
                ctrl.pendingSelect = res.path;
                ctrl.refresh();
                win.showSnack("Renamed to \"" + text + "\"", false);
                rootItem.forceActiveFocus();
            });
            return;
        }
        if (current.action === "delete") {
            const paths = current.paths || [];
            win.dialog = null;
            ctrl.deletePermanent(paths, res => {
                const done = res.done || [];
                const errors = res.errors || [];
                if (done.length > 0)
                    ctrl.refresh();
                if (errors.length > 0)
                    win.showSnack(errors[0], true);
                else if (done.length > 0)
                    win.showSnack("Deleted " + Fmt.itemCount(done.length), false);
                rootItem.forceActiveFocus();
            });
            return;
        }
        if (current.action === "location") {
            if (text.length === 0) {
                win.setDialogError("Enter a path.");
                return;
            }
            win.dialog = null;
            ctrl.navigate(text);
            rootItem.forceActiveFocus();
            return;
        }
        if (current.action === "info") {
            win.dialog = null;
            rootItem.forceActiveFocus();
            return;
        }
        if (current.action === "emptyTrash") {
            win.dialog = null;
            ctrl.enqueueOp("emptytrash", [], res => {
                if ((res.removed || 0) > 0 || (res.errors || []).length === 0)
                    ctrl.refresh();
                if ((res.errors || []).length > 0)
                    win.showSnack(res.errors[0], true);
                else
                    win.showSnack("Trash emptied", false);
                rootItem.forceActiveFocus();
            });
        }
    }

    // ---- Clipboard & extra actions -----------------------------------------
    function copySelection(cut: bool): void {
        const paths = win.targetPaths();
        if (paths.length === 0)
            return;
        FileManager.setClipboard(paths, cut);
        win.showSnack((cut ? "Cut " : "Copied ") + Fmt.itemCount(paths.length), false);
    }

    function pasteInto(dest: string): void {
        const paths = FileManager.clipboardPaths.slice();
        if (paths.length === 0)
            return;
        const isCut = FileManager.clipboardCut;
        const sameFolder = dest === ctrl.currentPath;
        if (sameFolder && ctrl.searchMode)
            ctrl.query = "";
        const callback = res => {
            const done = res.done || [];
            const errors = res.errors || [];
            if (isCut) {
                const remaining = FileManager.clipboardPaths.filter(path => done.indexOf(path) === -1);
                if (remaining.length === 0)
                    FileManager.clearClipboard();
                else
                    FileManager.setClipboard(remaining, true);
            }
            if (done.length > 0 && sameFolder) {
                ctrl.pendingSelect = done[0];
                ctrl.refresh();
            }
            if (done.length > 0) {
                const where = sameFolder ? "here" : "to \"" + Fmt.basename(dest) + "\"";
                win.showSnack((isCut ? "Moved " : "Copied ") + Fmt.itemCount(done.length) + " " + where, false);
            }
            if (errors.length > 0)
                win.showSnack(errors[0], true);
        };
        if (isCut)
            ctrl.moveInto(paths, dest, callback);
        else
            ctrl.copyInto(paths, dest, callback);
    }

    function pasteClipboard(): void {
        win.pasteInto(ctrl.currentPath);
    }

    function copyPathAction(): void {
        const paths = win.targetPaths();
        if (paths.length === 0)
            return;
        Quickshell.clipboardText = paths.join("\n");
        win.showSnack(paths.length > 1 ? "Copied " + paths.length + " paths" : "Copied path to clipboard", false);
    }

    function invertSelection(): void {
        const items = ctrl.items;
        if (items.length === 0)
            return;
        const selected = {};
        for (let i = 0; i < win.selection.length; i++)
            selected[win.selection[i]] = true;
        const next = [];
        for (let j = 0; j < items.length; j++) {
            if (!selected[items[j].path])
                next.push(items[j].path);
        }
        win.selection = next;
        if (next.length > 0) {
            const last = next[next.length - 1];
            const lastIndex = items.findIndex(entry => entry.path === last);
            if (lastIndex >= 0) {
                win.cursor = lastIndex;
                win.cursorPath = last;
            }
            const firstIndex = items.findIndex(entry => entry.path === next[0]);
            if (firstIndex >= 0)
                win.anchorIndex = firstIndex;
        }
    }

    function openInTerminal(dir: string): void {
        Quickshell.execDetached(["kitty", "--directory", dir && dir.length > 0 ? dir : ctrl.currentPath]);
    }

    // ---- Context menu ------------------------------------------------------
    function buildItemMenu(): var {
        const entries = win.selectedEntries;
        const single = entries.length === 1;
        const entry = single ? entries[0] : null;
        const isDir = single && entry !== null && entry.isDir;
        const items = [];
        items.push({ id: "open", label: isDir ? "Open folder" : "Open", icon: "open_in_new", shortcut: "Enter", enabled: single });
        if (isDir)
            items.push({ id: "openWindow", label: "Open in new window", icon: "launch" });
        if (isDir && FileManager.clipboardPaths.length > 0 && !ctrl.opBusy)
            items.push({ id: "pasteInto", label: FileManager.clipboardCut ? "Move into folder" : "Paste into folder", icon: "content_paste" });
        if (single && entry !== null && !entry.isDir)
            items.push({ id: "containing", label: "Open containing folder", icon: "folder_open" });
        if (single && entry !== null && entry.kind === "archive")
            items.push({ id: "extract", label: "Extract here", icon: "folder_zip" });
        items.push({ id: "openTerminal", label: "Open in terminal", icon: "terminal" });
        items.push({ id: "sep", separator: true });
        items.push({ id: "cut", label: "Cut", icon: "content_cut", shortcut: "Ctrl+X" });
        items.push({ id: "copy", label: "Copy", icon: "content_copy", shortcut: "Ctrl+C" });
        items.push({ id: "rename", label: "Rename…", icon: "edit", shortcut: "F2", enabled: single });
        items.push({ id: "copyPath", label: entries.length > 1 ? "Copy paths" : "Copy path", icon: "link" });
        items.push({ id: "sep", separator: true });
        if (ctrl.inTrash) {
            items.push({ id: "restore", label: "Restore", icon: "restore_from_trash" });
            items.push({ id: "trash", label: "Delete permanently", icon: "delete_forever", shortcut: "Delete", danger: true });
        } else {
            items.push({ id: "trash", label: "Move to Trash", icon: "delete", shortcut: "Delete" });
            items.push({ id: "delete", label: "Delete permanently", icon: "delete_forever", shortcut: "Shift+Delete", danger: true });
        }
        items.push({ id: "sep", separator: true });
        items.push({ id: "properties", label: "Properties", icon: "info" });
        return items;
    }

    function buildBackgroundMenu(): var {
        const sortBy = Config.fileManager.sortBy || "name";
        const items = [
            { id: "newFolder", label: "New folder", icon: "create_new_folder", shortcut: "Ctrl+Shift+N" },
            { id: "newFile", label: "New file", icon: "note_add" },
            { id: "newWindow", label: "New window", icon: "add", shortcut: "Ctrl+N" },
            { id: "paste", label: FileManager.clipboardCut ? "Move items here" : "Paste", icon: "content_paste", shortcut: "Ctrl+V", enabled: FileManager.clipboardPaths.length > 0 && !ctrl.opBusy },
            { id: "sep", separator: true },
            { id: "selectAll", label: "Select all", icon: "select_all", shortcut: "Ctrl+A", enabled: ctrl.items.length > 0 },
            { id: "invertSelection", label: "Invert selection", icon: "deselect", shortcut: "Ctrl+I", enabled: ctrl.items.length > 0 },
            { id: "sep", separator: true },
            { id: "sortName", label: "Sort by name", icon: "sort_by_alpha", checked: sortBy === "name" },
            { id: "sortSize", label: "Sort by size", icon: "sort", checked: sortBy === "size" },
            { id: "sortModified", label: "Sort by modified", icon: "schedule", checked: sortBy === "modified" },
            { id: "sortDescending", label: "Descending order", icon: "swap_vert", checked: !!Config.fileManager.sortDescending },
            { id: "sep", separator: true },
            { id: "toggleHidden", label: "Show hidden files", icon: "visibility", shortcut: "Ctrl+H", checked: !!Config.fileManager.showHidden },
            { id: "refresh", label: "Refresh", icon: "refresh", shortcut: "F5" },
            { id: "openTerminal", label: "Open in terminal", icon: "terminal" },
            { id: "location", label: "Edit path…", icon: "edit", shortcut: "Ctrl+L" }
        ];
        if (ctrl.inTrash) {
            items.push({ id: "sep", separator: true });
            items.push({ id: "emptyTrash", label: "Empty Trash", icon: "delete_forever", danger: true });
        }
        return items;
    }

    function openContextMenu(index: int, sceneX: real, sceneY: real): void {
        if (index >= 0) {
            const entry = ctrl.items[index];
            if (!entry)
                return;
            if (win.selection.indexOf(entry.path) === -1)
                win.selection = [entry.path];
            win.cursor = index;
            win.cursorPath = entry.path;
            win.anchorIndex = index;
            win.menuIndex = index;
            win.menuItems = win.buildItemMenu();
        } else {
            win.menuIndex = -1;
            win.menuItems = win.buildBackgroundMenu();
        }
        rootItem.forceActiveFocus();
        win.menuX = sceneX;
        win.menuY = sceneY;
        win.menuOpen = true;
    }

    function closeMenu(): void {
        win.menuOpen = false;
        win.menuItems = [];
        win.menuIndex = -1;
    }

    function triggerMenu(id: string): void {
        const index = win.menuIndex;
        const entry = index >= 0 ? ctrl.items[index] : null;
        win.closeMenu();
        switch (id) {
        case "open":
            if (index >= 0)
                win.activateIndex(index);
            break;
        case "openWindow":
            if (entry && entry.isDir)
                FileManager.launch(entry.path);
            break;
        case "pasteInto":
            if (entry && entry.isDir)
                win.pasteInto(entry.path);
            break;
        case "containing":
            if (entry)
                win.openContaining(entry.path);
            break;
        case "extract":
            if (entry && entry.kind === "archive") {
                ctrl.enqueueOp("extract", [entry.path, ctrl.currentPath], res => {
                    if (!res.ok) {
                        win.showSnack(res.error || "Could not extract the archive.", true);
                        return;
                    }
                    if (ctrl.searchMode)
                        ctrl.query = "";
                    ctrl.pendingSelect = res.path;
                    ctrl.refresh();
                    win.showSnack("Extracted to \"" + Fmt.basename(res.path) + "\"", false);
                });
            }
            break;
        case "openTerminal":
            win.openInTerminal(entry && entry.isDir ? entry.path : entry ? Fmt.dirname(entry.path) : ctrl.currentPath);
            break;
        case "cut":
            win.copySelection(true);
            break;
        case "copy":
            win.copySelection(false);
            break;
        case "rename":
            win.requestRename();
            break;
        case "copyPath":
            win.copyPathAction();
            break;
        case "restore": {
            const restorePaths = win.targetPaths();
            if (restorePaths.length === 0)
                break;
            ctrl.enqueueOp("restore", restorePaths, res => {
                const done = res.done || [];
                const errors = res.errors || [];
                if (done.length > 0)
                    ctrl.refresh();
                if (errors.length > 0)
                    win.showSnack(errors[0], true);
                else if (done.length > 0)
                    win.showSnack("Restored " + Fmt.itemCount(done.length), false);
            });
            break;
        }
        case "trash":
            win.requestDelete(false);
            break;
        case "delete":
            win.requestDelete(true);
            break;
        case "properties":
            win.requestProperties();
            break;
        case "newFolder":
            win.requestNewFolder();
            break;
        case "newFile":
            win.requestNewFile();
            break;
        case "newWindow":
            FileManager.launch(ctrl.currentPath);
            break;
        case "paste":
            win.pasteClipboard();
            break;
        case "selectAll":
            win.selection = ctrl.items.map(item => item.path);
            win.anchorIndex = 0;
            if (ctrl.items.length > 0) {
                win.cursor = 0;
                win.cursorPath = ctrl.items[0].path;
            }
            break;
        case "invertSelection":
            win.invertSelection();
            break;
        case "sortName":
            Config.fileManager.sortBy = "name";
            break;
        case "sortSize":
            Config.fileManager.sortBy = "size";
            break;
        case "sortModified":
            Config.fileManager.sortBy = "modified";
            break;
        case "sortDescending":
            Config.fileManager.sortDescending = !Config.fileManager.sortDescending;
            break;
        case "toggleHidden":
            Config.fileManager.showHidden = !Config.fileManager.showHidden;
            break;
        case "refresh":
            win.refresh();
            break;
        case "location":
            toolbar.editPath();
            break;
        case "emptyTrash":
            win.requestEmptyTrash();
            break;
        default:
            break;
        }
    }

    // ---- Snackbar ----------------------------------------------------------
    function showSnack(text: string, isError: bool): void {
        win.snackText = text;
        win.snackError = !!isError;
        win.snackShown = true;
        snackTimer.restart();
    }

    Timer {
        id: snackTimer
        interval: 4000
        repeat: false
        onTriggered: win.snackShown = false
    }

    // ---- Status / empty-state helpers --------------------------------------
    function overlayText(): string {
        if (ctrl.error.length > 0)
            return ctrl.error;
        if (ctrl.items.length > 0)
            return "";
        if (ctrl.loading)
            return "Loading…";
        if (ctrl.searchMode)
            return ctrl.searching ? "Searching…" : "No matches for \"" + ctrl.query.trim() + "\"";
        if (ctrl.dirEntries.length > 0 && !Config.fileManager.showHidden)
            return "Only hidden items here";
        return "This folder is empty";
    }

    function overlayIcon(): string {
        if (ctrl.error.length > 0)
            return "folder_off";
        if (ctrl.items.length > 0)
            return "";
        if (ctrl.loading || (ctrl.searchMode && ctrl.searching))
            return "hourglass_top";
        if (ctrl.searchMode)
            return "search_off";
        if (ctrl.dirEntries.length > 0 && !Config.fileManager.showHidden)
            return "visibility_off";
        return "folder_open";
    }

    function overlayHint(): string {
        if (ctrl.error.length > 0)
            return "Press Backspace to go up, or pick another place.";
        if (ctrl.searchMode && !ctrl.searching && ctrl.items.length === 0)
            return ctrl.searchTruncated ? "Search took too long and was truncated." : "Try a different search term.";
        if (ctrl.items.length === 0 && !ctrl.loading && !ctrl.searchMode
                && ctrl.dirEntries.length > 0 && !Config.fileManager.showHidden)
            return "Press Ctrl+H to show hidden files.";
        return "";
    }

    function opLabel(): string {
        switch (ctrl.currentOp) {
        case "mkdir":
            return "Creating folder";
        case "rename":
            return "Renaming";
        case "copy":
            return "Copying";
        case "move":
            return "Moving";
        case "trash":
            return "Moving to Trash";
        case "delete":
            return "Deleting";
        case "newfile":
            return "Creating file";
        case "extract":
            return "Extracting";
        case "restore":
            return "Restoring";
        case "emptytrash":
            return "Emptying Trash";
        default:
            return "Working";
        }
    }

    function statusText(): string {
        if (ctrl.opBusy)
            return win.opLabel() + "…";
        if (ctrl.searchMode) {
            let text = ctrl.items.length + (ctrl.items.length === 1 ? " match" : " matches");
            if (ctrl.searching)
                text += " · searching…";
            else if (ctrl.searchTruncated)
                text += " · showing first results";
            return text;
        }
        if (ctrl.loading && ctrl.items.length === 0)
            return "Loading…";
        let text = Fmt.itemCount(ctrl.items.length);
        if (win.selection.length > 0) {
            text += " · " + win.selection.length + " selected";
            if (win.selectedSize > 0)
                text += " (" + Fmt.formatSize(win.selectedSize) + ")";
        }
        return text;
    }

    function spaceText(): string {
        if (ctrl.inTrash)
            return "Trash";
        if (ctrl.spaceTotal <= 0)
            return "";
        return Fmt.formatSize(ctrl.spaceFree) + " free of " + Fmt.formatSize(ctrl.spaceTotal);
    }

    // ---- Keyboard ----------------------------------------------------------
    function handleKey(event): bool {
        if (win.dialog)
            return false;
        if (win.menuOpen) {
            win.closeMenu();
            return true;
        }
        const mods = event.modifiers;
        const ctrlDown = (mods & Qt.ControlModifier) !== 0;
        const shiftDown = (mods & Qt.ShiftModifier) !== 0;
        const altDown = (mods & Qt.AltModifier) !== 0;
        const gridMode = Config.fileManager.view === "grid";
        const step = gridMode ? gridView.columns : 1;

        if (ctrlDown) {
            switch (event.key) {
            case Qt.Key_F:
                toolbar.focusSearch();
                return true;
            case Qt.Key_L:
                toolbar.editPath();
                return true;
            case Qt.Key_H:
                Config.fileManager.showHidden = !Config.fileManager.showHidden;
                return true;
            case Qt.Key_A:
                win.selection = ctrl.items.map(entry => entry.path);
                win.anchorIndex = 0;
                if (ctrl.items.length > 0) {
                    win.cursor = 0;
                    win.cursorPath = ctrl.items[0].path;
                }
                return true;
            case Qt.Key_I:
                win.invertSelection();
                return true;
            case Qt.Key_C:
                win.copySelection(false);
                return true;
            case Qt.Key_X:
                win.copySelection(true);
                return true;
            case Qt.Key_V:
                win.pasteClipboard();
                return true;
            case Qt.Key_N:
                if (shiftDown)
                    win.requestNewFolder();
                else
                    FileManager.launch("");
                return true;
            case Qt.Key_W:
                FileManager.closeWindow(win.windowKey);
                return true;
            default:
                return false;
            }
        }
        if (altDown) {
            if (event.key === Qt.Key_Left) {
                win.goBack();
                return true;
            }
            if (event.key === Qt.Key_Right) {
                win.goForward();
                return true;
            }
            return false;
        }
        // Type-to-search: a printable character jumps into the search field.
        if (event.key !== Qt.Key_Space && event.text.length === 1 && event.text.charCodeAt(0) >= 32) {
            ctrl.query = event.text;
            toolbar.focusSearchEnd();
            return true;
        }
        switch (event.key) {
        case Qt.Key_Up:
            win.moveCursorTo(win.cursor - step, shiftDown);
            return true;
        case Qt.Key_Down:
            win.moveCursorTo(win.cursor + step, shiftDown);
            return true;
        case Qt.Key_Left:
            if (gridMode) {
                win.moveCursorTo(win.cursor - 1, shiftDown);
                return true;
            }
            return false;
        case Qt.Key_Right:
            if (gridMode) {
                win.moveCursorTo(win.cursor + 1, shiftDown);
                return true;
            }
            return false;
        case Qt.Key_Home:
            win.moveCursorTo(0, shiftDown);
            return true;
        case Qt.Key_End:
            win.moveCursorTo(ctrl.items.length - 1, shiftDown);
            return true;
        case Qt.Key_PageUp:
            win.moveCursorTo(win.cursor - (gridMode ? gridView.columns * 3 : 8), shiftDown);
            return true;
        case Qt.Key_PageDown:
            win.moveCursorTo(win.cursor + (gridMode ? gridView.columns * 3 : 8), shiftDown);
            return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            win.activateIndex(win.cursor);
            return true;
        case Qt.Key_Backspace:
            win.goUp();
            return true;
        case Qt.Key_Delete:
            win.requestDelete(shiftDown);
            return true;
        case Qt.Key_F2:
            win.requestRename();
            return true;
        case Qt.Key_F5:
            win.refresh();
            return true;
        case Qt.Key_Escape:
            win.handleEscape();
            return true;
        case Qt.Key_Space: {
            const entry = win.focusedEntry;
            if (!entry)
                return false;
            const next = win.selection.slice();
            const at = next.indexOf(entry.path);
            if (at === -1)
                next.push(entry.path);
            else
                next.splice(at, 1);
            win.selection = next;
            win.anchorIndex = win.cursor;
            return true;
        }
        default:
            return false;
        }
    }

    // ---- Window surface ----------------------------------------------------
    Rectangle {
        anchors.fill: parent
        radius: screenTokens.radii.cardLarge
        color: Colors.surface
        antialiasing: true

        Behavior on color {
            CAnim {}
        }
    }

    FileManagerController {
        id: ctrl
        startPath: win.modelData.path
    }

    Item {
        id: rootItem

        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (win.handleKey(event))
                event.accepted = true;
        }

        Connections {
            target: ctrl
            function onListed() {
                win.applyPendingSelection();
            }
            function onItemsChanged() {
                win.syncItems();
            }
            function onMessage(text, isError) {
                win.showSnack(text, isError);
            }
            function onQueryChanged() {
                if (ctrl.query.length === 0) {
                    win.cursor = 0;
                    win.cursorPath = "";
                }
            }
        }

        FileManagerSidebar {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 224
            places: ctrl.places
            mounts: ctrl.mounts
            currentPath: ctrl.currentPath
            trashPath: ctrl.trashPath
            inTrash: ctrl.inTrash
            onNavigate: path => win.navigateTo(path)
        }

        StyledRect {
            id: panel

            x: 236
            y: 12
            width: parent.width - 236 - 12
            height: parent.height - 24
            radius: screenTokens.radii.card
            color: Colors.surface_container
            clip: true

            Behavior on color {
                CAnim {}
            }

            FileManagerToolbar {
                id: toolbar

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 16
                anchors.rightMargin: 12
                anchors.topMargin: 12
                canBack: ctrl.canBack
                canForward: ctrl.canForward
                canUp: ctrl.canUp
                searching: ctrl.searching
                query: ctrl.query
                placeholder: "Search in " + (ctrl.folderName === "/" ? "root" : (ctrl.folderName || "folder"))
                currentPath: ctrl.currentPath
                selectionCount: win.selectionCount
                hasClipboard: FileManager.clipboardPaths.length > 0
                clipboardCut: FileManager.clipboardCut
                opBusy: ctrl.opBusy

                onBack: win.goBack()
                onForward: win.goForward()
                onUp: win.goUp()
                onRefresh: win.refresh()
                onCloseRequested: FileManager.closeWindow(win.windowKey)
                onNavigatePath: path => win.navigateTo(path)
                onCopyPathRequested: {
                    Quickshell.clipboardText = ctrl.currentPath;
                    win.showSnack("Copied path to clipboard", false);
                }
                onPathEditClosed: rootItem.forceActiveFocus()
                onQueryEdited: text => ctrl.query = text
                onSearchUp: win.moveCursorTo(win.cursor - (Config.fileManager.view === "grid" ? gridView.columns : 1), false)
                onSearchDown: win.moveCursorTo(win.cursor + (Config.fileManager.view === "grid" ? gridView.columns : 1), false)
                onSearchActivate: win.activateIndex(win.cursor)
                onSearchEscape: win.handleSearchEscape()
                onNewFolder: win.requestNewFolder()
                onRename: win.requestRename()
                onCopy: win.copySelection(false)
                onCut: win.copySelection(true)
                onPaste: win.pasteClipboard()
                onDeleteRequested: win.requestDelete(false)
            }

            Item {
                id: contentArea

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: toolbar.bottom
                anchors.bottom: statusBar.top
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 6

                Item {
                    id: viewArea

                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.right: previewPanel.visible ? previewPanel.left : parent.right
                    anchors.rightMargin: previewPanel.visible ? 12 : 0

                    FileManagerListView {
                        id: listView

                        anchors.fill: parent
                        opacity: Config.fileManager.view !== "grid" ? 1 : 0
                        visible: opacity > 0.001
                        enabled: Config.fileManager.view !== "grid"
                        items: enabled ? ctrl.items : []

                        Behavior on opacity {
                            Anim {
                                type: Anim.DefaultEffects
                            }
                        }
                        cursorIndex: win.cursor
                        selectedPaths: win.selection
                        searchMode: ctrl.searchMode
                        sortBy: Config.fileManager.sortBy
                        sortDescending: Config.fileManager.sortDescending
                        onItemClicked: (index, modifiers) => win.handleItemClick(index, modifiers)
                        onItemDoubleClicked: index => win.activateIndex(index)
                        onSortRequested: field => win.handleSort(field)
                        onContextRequested: (index, sceneX, sceneY) => win.openContextMenu(index, sceneX, sceneY)
                        onMarqueeChanged: paths => win.handleMarquee(paths)
                    }

                    FileManagerGridView {
                        id: gridView

                        anchors.fill: parent
                        opacity: Config.fileManager.view === "grid" ? 1 : 0
                        visible: opacity > 0.001
                        enabled: Config.fileManager.view === "grid"
                        items: enabled ? ctrl.items : []

                        Behavior on opacity {
                            Anim {
                                type: Anim.DefaultEffects
                            }
                        }
                        cursorIndex: win.cursor
                        selectedPaths: win.selection
                        searchMode: ctrl.searchMode
                        onItemClicked: (index, modifiers) => win.handleItemClick(index, modifiers)
                        onItemDoubleClicked: index => win.activateIndex(index)
                        onContextRequested: (index, sceneX, sceneY) => win.openContextMenu(index, sceneX, sceneY)
                        onMarqueeChanged: paths => win.handleMarquee(paths)
                    }

                    // Empty, loading, no matches and error state.
                    Item {
                        anchors.fill: parent
                        visible: win.overlayText().length > 0
                        z: 600

                        Column {
                            anchors.centerIn: parent
                            width: Math.min(parent.width - 40, 360)
                            spacing: 10

                            MaterialIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                icon: win.overlayIcon()
                                size: 44
                                color: Colors.on_surface_variant
                                opacity: 0.85
                            }

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: win.overlayText()
                                color: Colors.on_surface
                                font.family: screenTokens.fonts.ui
                                font.pixelSize: 15
                                font.weight: Font.Medium
                                wrapMode: Text.Wrap
                            }

                            Text {
                                width: parent.width
                                visible: text.length > 0
                                horizontalAlignment: Text.AlignHCenter
                                text: win.overlayHint()
                                color: Colors.on_surface_variant
                                font.family: screenTokens.fonts.ui
                                font.pixelSize: screenTokens.fonts.caption
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }

                FileManagerPreview {
                    id: previewPanel

                    visible: Config.fileManager.showPreview
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 292
                    entry: win.previewEntry
                    selectedCount: win.selectionCount
                    selectedSize: win.selectedSize
                }
            }

            Item {
                id: statusBar

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                anchors.bottomMargin: 6
                height: 28

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.statusText()
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.spaceText()
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                }
            }
        }

        FileManagerSnackbar {
            text: win.snackText
            isError: win.snackError
            shown: win.snackShown
        }

        FileManagerContextMenu {
            id: contextMenu
            open: win.menuOpen
            items: win.menuItems
            atX: win.menuX
            atY: win.menuY
            onTriggered: id => win.triggerMenu(id)
            onDismissed: win.closeMenu()
        }

        FileManagerDialog {
            id: dialogBox
            dialog: win.dialog
            onConfirmed: value => win.confirmDialog(value)
            onCancelled: win.cancelDialog()
        }
    }
}
