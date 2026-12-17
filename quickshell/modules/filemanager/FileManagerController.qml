import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "FmFormat.js" as Fmt

// Per-window file manager state: directory listing, recursive search,
// navigation history, places/mounts and queued file operations. One instance
// lives inside every FileManagerWindow, so multiple windows stay independent
// (the copy/cut clipboard itself is shared through FileManager.qml).
Item {
    id: root

    property string startPath: FileManager.startFolder()
    // Absolute path the next listing should select (set before refresh/navigation).
    property string pendingSelect: ""

    property string currentPath: ""
    property string folderName: ""
    property string parentPath: "/"
    property var dirEntries: []
    property var searchResults: []
    property string query: ""
    property bool loading: false
    property bool searching: false
    property bool searchTruncated: false
    property string error: ""
    property bool inTrash: false
    property real spaceFree: 0
    property real spaceTotal: 0
    property bool ready: false
    property bool opBusy: false
    property string currentOp: ""
    property var places: []
    property var mounts: []
    property string trashPath: ""
    property var backStack: []
    property var forwardStack: []

    readonly property bool searchMode: root.query.trim().length > 0
    readonly property bool canBack: root.backStack.length > 0
    readonly property bool canForward: root.forwardStack.length > 0
    readonly property bool canUp: root.currentPath !== "" && root.currentPath !== "/"

    // Visible, filtered and sorted entries for the current view.
    readonly property var items: {
        const source = root.searchMode ? root.searchResults : root.dirEntries;
        const showHidden = Config.fileManager.showHidden;
        const sortBy = Config.fileManager.sortBy || "name";
        const descending = !!Config.fileManager.sortDescending;
        const list = [];
        for (let i = 0; i < source.length; i++) {
            const entry = source[i];
            if (!showHidden && entry.isHidden)
                continue;
            list.push(entry);
        }
        list.sort((a, b) => {
            if (a.isDir !== b.isDir)
                return a.isDir ? -1 : 1;
            let cmp = 0;
            if (sortBy === "size")
                cmp = (Number(a.size) || 0) - (Number(b.size) || 0);
            else if (sortBy === "modified")
                cmp = (Number(a.mtime) || 0) - (Number(b.mtime) || 0);
            if (cmp === 0)
                cmp = a.name.localeCompare(b.name, undefined, { numeric: true, sensitivity: "base" });
            return descending ? -cmp : cmp;
        });
        return list;
    }

    signal listed
    signal message(string text, bool isError)

    property int listSeq: 0
    property string listPending: ""
    property int searchSeq: 0
    property var opQueue: []

    function helperArgs(op: string, args): var {
        return ["python3", FileManager.helperPath, op].concat(args ?? []);
    }

    function parseJson(text): var {
        try {
            const value = JSON.parse(String(text || ""));
            return (value && typeof value === "object") ? value : null;
        } catch (error) {
            return null;
        }
    }

    function load(): void {
        if (!placesProc.running)
            placesProc.running = true;
        root.loadPath(root.startPath, false);
    }

    // ---- Navigation --------------------------------------------------------
    function loadPath(path: string, pushHistory: bool): void {
        let target = FileManager.expandPath(path);
        if (target.length > 1 && target.endsWith("/"))
            target = target.slice(0, -1);
        if (pushHistory && root.currentPath.length > 0 && root.currentPath !== target) {
            const back = root.backStack.slice();
            if (back.length === 0 || back[back.length - 1] !== root.currentPath)
                back.push(root.currentPath);
            root.backStack = back;
            root.forwardStack = [];
        }
        root.cancelSearch();
        root.query = "";
        root.searchResults = [];
        root.currentPath = target;
        root.folderName = Fmt.basename(target);
        root.parentPath = Fmt.dirname(target);
        root.loading = true;
        root.error = "";
        root.dirEntries = [];
        root.requestList(target);
    }

    function navigate(path: string, selectPath): void {
        root.pendingSelect = selectPath ?? "";
        root.loadPath(path, true);
    }

    function goBack(): void {
        if (!root.canBack)
            return;
        const back = root.backStack.slice();
        const prev = back.pop();
        const forward = root.forwardStack.slice();
        forward.push(root.currentPath);
        root.backStack = back;
        root.forwardStack = forward;
        root.pendingSelect = root.currentPath;
        root.loadPath(prev, false);
    }

    function goForward(): void {
        if (!root.canForward)
            return;
        const forward = root.forwardStack.slice();
        const next = forward.pop();
        const back = root.backStack.slice();
        back.push(root.currentPath);
        root.forwardStack = forward;
        root.backStack = back;
        root.pendingSelect = root.currentPath;
        root.loadPath(next, false);
    }

    function goUp(): void {
        if (!root.canUp)
            return;
        root.pendingSelect = root.currentPath;
        root.loadPath(root.parentPath, true);
    }

    function refresh(): void {
        if (root.currentPath.length === 0)
            return;
        root.requestList(root.currentPath);
        if (!placesProc.running && root.ready)
            placesProc.running = true;
    }

    function requestList(path: string): void {
        if (listProc.running) {
            root.listPending = path;
            return;
        }
        root.startList(path);
    }

    function startList(path: string): void {
        root.listSeq += 1;
        listProc.seq = root.listSeq;
        listProc.requestedPath = path;
        listProc.output = "";
        listProc.command = root.helperArgs("list", [path]);
        root.loading = true;
        listProc.running = true;
    }

    function applyList(data, requestedPath: string): void {
        if (data && data.isFile) {
            const parent = data.parent || Fmt.dirname(data.path || requestedPath);
            root.pendingSelect = data.path || requestedPath;
            root.loadPath(parent, false);
            return;
        }
        if (!data || !data.ok) {
            root.error = (data && data.error) || "Could not open this folder.";
            root.parentPath = Fmt.dirname(root.currentPath);
            root.dirEntries = [];
            root.loading = false;
            root.listed();
            return;
        }
        root.currentPath = data.path;
        root.folderName = data.name || "/";
        root.parentPath = data.parent || "/";
        root.inTrash = !!data.inTrash;
        root.spaceFree = Number(data.spaceFree) || 0;
        root.spaceTotal = Number(data.spaceTotal) || 0;
        if (data.trash)
            root.trashPath = data.trash;
        root.dirEntries = data.entries || [];
        root.loading = false;
        root.error = "";
        root.listed();
    }

    // ---- Search ------------------------------------------------------------
    function cancelSearch(): void {
        searchDebounce.stop();
        root.searchSeq += 1;
        root.searching = false;
        root.searchTruncated = false;
        if (searchProc.running)
            searchProc.running = false;
    }

    function startSearch(): void {
        const needle = root.query.trim();
        if (needle.length === 0)
            return;
        if (searchProc.running) {
            root.searchSeq += 1;
            searchProc.running = false;
        }
        root.searchSeq += 1;
        searchProc.seq = root.searchSeq;
        searchProc.forQuery = needle;
        searchProc.forRoot = root.currentPath;
        searchProc.output = "";
        searchProc.command = root.helperArgs("search", [
            root.currentPath, needle,
            Config.fileManager.showHidden ? "1" : "0", "250"
        ]);
        root.searching = true;
        searchProc.running = true;
    }

    onQueryChanged: {
        searchDebounce.stop();
        if (searchProc.running) {
            root.searchSeq += 1;
            searchProc.running = false;
        }
        if (root.query.trim().length === 0) {
            root.searching = false;
            root.searchTruncated = false;
            root.searchResults = [];
            return;
        }
        root.searching = true;
        searchDebounce.restart();
    }

    // ---- Opening files -----------------------------------------------------
    function openPath(path: string): void {
        if (!path || openProc.running)
            return;
        openProc.errorText = "";
        openProc.target = path;
        openProc.command = ["xdg-open", path];
        openProc.running = true;
    }

    // ---- Queued operations -------------------------------------------------
    function enqueueOp(op: string, args, callback): void {
        const queue = root.opQueue.slice();
        queue.push({ op: op, args: args ?? [], callback: typeof callback === "function" ? callback : null });
        root.opQueue = queue;
        if (!opProc.running)
            root.startNextOp();
    }

    function startNextOp(): void {
        if (root.opQueue.length === 0) {
            root.opBusy = false;
            root.currentOp = "";
            return;
        }
        const next = root.opQueue[0];
        root.opQueue = root.opQueue.slice(1);
        root.opBusy = true;
        root.currentOp = next.op;
        opProc.callback = next.callback;
        opProc.output = "";
        opProc.command = root.helperArgs(next.op, next.args);
        opProc.running = true;
    }

    function makeFolder(name: string, callback): void {
        root.enqueueOp("mkdir", [root.currentPath, name], callback);
    }

    function rename(path: string, name: string, callback): void {
        root.enqueueOp("rename", [path, name], callback);
    }

    function trash(paths, callback): void {
        root.enqueueOp("trash", (paths ?? []).slice(), callback);
    }

    function deletePermanent(paths, callback): void {
        root.enqueueOp("delete", (paths ?? []).slice(), callback);
    }

    function copyInto(paths, dest: string, callback): void {
        root.enqueueOp("copy", [dest].concat(paths ?? []), callback);
    }

    function moveInto(paths, dest: string, callback): void {
        root.enqueueOp("move", [dest].concat(paths ?? []), callback);
    }

    Component.onCompleted: root.load()

    Connections {
        target: Config.fileManager

        function onShowHiddenChanged() {
            if (root.searchMode)
                searchDebounce.restart();
        }
    }

    onItemsChanged: {
        if (root.items.length === 0 && root.searchMode && !root.searching)
            root.searching = false;
    }

    Timer {
        id: searchDebounce
        interval: 220
        repeat: false
        onTriggered: root.startSearch()
    }

    Process {
        id: listProc

        command: []
        property string output: ""
        property int seq: 0
        property string requestedPath: ""

        stdout: StdioCollector {
            onStreamFinished: listProc.output = String(this.text || "")
        }
        onExited: (exitCode, exitStatus) => {
            if (listProc.seq === root.listSeq)
                root.applyList(root.parseJson(listProc.output), listProc.requestedPath);
            if (root.listPending.length > 0) {
                const next = root.listPending;
                root.listPending = "";
                root.startList(next);
            }
        }
    }

    Process {
        id: searchProc

        command: []
        property string output: ""
        property int seq: 0
        property string forQuery: ""
        property string forRoot: ""

        stdout: StdioCollector {
            onStreamFinished: searchProc.output = String(this.text || "")
        }
        onExited: (exitCode, exitStatus) => {
            if (searchProc.seq !== root.searchSeq)
                return;
            const data = root.parseJson(searchProc.output);
            if (!data || !data.ok || searchProc.forQuery !== root.query.trim() || searchProc.forRoot !== root.currentPath) {
                root.searching = false;
                return;
            }
            root.searchResults = data.results || [];
            root.searchTruncated = !!data.truncated;
            root.searching = false;
        }
    }

    Process {
        id: placesProc

        command: ["python3", FileManager.helperPath, "places"]
        property string output: ""

        stdout: StdioCollector {
            onStreamFinished: placesProc.output = String(this.text || "")
        }
        onExited: (exitCode, exitStatus) => {
            const data = root.parseJson(placesProc.output);
            if (data && data.ok) {
                root.places = data.places || [];
                root.mounts = data.mounts || [];
                if (data.trash)
                    root.trashPath = data.trash;
            } else if (root.places.length === 0) {
                root.places = [{ id: "home", label: "Home", icon: "home", path: FileManager.home, kind: "place" }];
            }
            root.ready = true;
        }
    }

    Process {
        id: opProc

        command: []
        property string output: ""
        property var callback: null

        stdout: StdioCollector {
            onStreamFinished: opProc.output = String(this.text || "")
        }
        onExited: (exitCode, exitStatus) => {
            const callback = opProc.callback;
            opProc.callback = null;
            const data = root.parseJson(opProc.output) || { ok: false, error: "Operation failed." };
            if (typeof callback === "function")
                callback(data);
            if (root.opQueue.length > 0)
                root.startNextOp();
            else {
                root.opBusy = false;
                root.currentOp = "";
            }
        }
    }

    Process {
        id: openProc

        command: []
        property string errorText: ""
        property string target: ""

        stderr: StdioCollector {
            onStreamFinished: openProc.errorText = String(this.text || "").trim()
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                const first = openProc.errorText.split("\n")[0];
                root.message("Could not open " + Fmt.basename(openProc.target) + (first ? ": " + first : ""), true);
            }
        }
    }
}
