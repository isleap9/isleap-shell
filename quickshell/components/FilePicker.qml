import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Wayland
import qs.config
import qs.services
import "filepicker"

// Native in-shell file picker (Quickshell layer-shell overlay) modelled on
// Caelestia's FileDialog: a centered 1000x600 rounded card with a 230px
// places sidebar, breadcrumb header, thumbnail grid with keyboard/double-click
// navigation and a Select/Cancel footer. No external dialog window is used.
PanelWindow {
    id: root

    visible: false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "isleap-file-picker"
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    screen: {
        const name = Hyprland.focusedMonitor?.name;
        return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
    }

    readonly property real cardWidth: Math.max(320, Math.min(1000, width - 64))
    readonly property real cardHeight: Math.max(240, Math.min(600, height - 64))
    readonly property real cardX: Math.round((width - root.cardWidth) / 2)
    readonly property real cardY: Math.round((height - root.cardHeight) / 2)

    mask: Region {
        x: Math.round(root.cardX)
        y: Math.round(root.cardY)
        width: Math.round(root.cardWidth)
        height: Math.round(root.cardHeight)
    }

    property string title: "Select a file"
    property string filterLabel: "Image files"
    property var filters: ["png", "jpg", "jpeg", "webp", "bmp", "gif", "jfif", "avif"]
    property bool folderMode: false
    property var cwd: ["Home"]
    property var entries: []
    property bool loading: false
    property int listSeq: 0
    property string pendingPath: ""

    readonly property string homeDir: Quickshell.env("HOME") || ""
    readonly property string currentPath: {
        if (root.cwd.length === 0)
            return root.homeDir;
        if (root.cwd[0] === "Home")
            return root.homeDir + (root.cwd.length > 1 ? "/" + root.cwd.slice(1).join("/") : "");
        return root.cwd.join("/");
    }
    readonly property bool selectionValid: fileGrid.selectionValid

    // Compute the path directly from cwd; reading a cached binding inside
    // onCwdChanged can still return the previous folder on the first click.
    function computePath(): string {
        const segments = root.cwd ?? [];
        if (segments.length === 0)
            return root.homeDir;
        if (segments[0] === "Home")
            return root.homeDir + (segments.length > 1 ? "/" + segments.slice(1).join("/") : "");
        return segments.join("/");
    }

    signal accepted(string path)
    signal rejected()

    function open(): void {
        const atHome = root.cwd.length === 1 && root.cwd[0] === "Home";
        if (!atHome)
            root.cwd = ["Home"];
        root.visible = true;
        Qt.callLater(() => {
            rootItem.forceActiveFocus();
            fileGrid.focusGrid();
        });
        if (atHome)
            root.refresh();
    }

    function close(): void {
        root.visible = false;
    }

    function refresh(): void {
        root.listSeq++;
        root.pendingPath = root.computePath();
        root.entries = [];
        root.loading = true;
        if (!listProc.running)
            root.startListing();
    }

    function startListing(): void {
        listProc.output = "";
        listProc.seq = root.listSeq;
        listProc.command = ["python3", "-c", root.listScript, root.pendingPath];
        listProc.running = true;
    }

    function acceptCurrent(): void {
        if (root.folderMode) {
            const dir = root.computePath();
            root.visible = false;
            root.accepted(dir);
            return;
        }
        if (!fileGrid.selectionValid)
            return;
        const path = fileGrid.currentEntry.path;
        root.visible = false;
        root.accepted(path);
    }

    function rejectDialog(): void {
        root.visible = false;
        root.rejected();
    }

    onCwdChanged: root.refresh()

    readonly property string listScript: "import os, sys, json\npath = sys.argv[1]\nout = []\ntry:\n    with os.scandir(path) as it:\n        for e in it:\n            if e.name.startswith('.'):\n                continue\n            try:\n                is_dir = e.is_dir()\n            except OSError:\n                is_dir = False\n            ext = '' if is_dir else os.path.splitext(e.name)[1].lower().lstrip('.')\n            is_image = (not is_dir) and ext in ('png','jpg','jpeg','webp','bmp','gif','jfif','avif')\n            out.append({'name': e.name, 'path': e.path, 'isDir': is_dir, 'suffix': ext, 'isImage': is_image})\nexcept OSError:\n    pass\nout.sort(key=lambda x: (not x['isDir'], x['name'].lower()))\nprint(json.dumps(out))"

    Process {
        id: listProc

        command: []
        property string output: ""
        property int seq: 0

        stdout: StdioCollector {
            onStreamFinished: listProc.output = String(this.text || "")
        }
        onExited: (exitCode, exitStatus) => {
            if (listProc.seq !== root.listSeq) {
                // A newer folder was requested while this listing was running:
                // start the pending listing once the old process has exited.
                Qt.callLater(() => {
                    if (!listProc.running && root.loading && listProc.seq !== root.listSeq)
                        root.startListing();
                });
                return;
            }
            root.loading = false;
            if (exitCode !== 0) {
                root.entries = [];
                return;
            }
            try {
                const parsed = JSON.parse(listProc.output);
                root.entries = Array.isArray(parsed) ? parsed : [];
            } catch (error) {
                root.entries = [];
            }
        }
    }

    Item {
        id: rootItem

        x: root.cardX
        y: root.cardY
        width: root.cardWidth
        height: root.cardHeight
        focus: true

        Rectangle {
            id: maskShape

            anchors.fill: parent
            radius: 28
            color: "white"
            visible: false
            layer.enabled: true
        }

        Item {
            anchors.fill: parent
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: maskShape
                autoPaddingEnabled: false
            }

            RowLayout {
                anchors.fill: parent
                spacing: 0

                PickerSidebar {
                    Layout.fillHeight: true
                    picker: root
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 0

                    PickerHeader {
                        Layout.fillWidth: true
                        picker: root
                    }

                    PickerGrid {
                        id: fileGrid
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        picker: root
                    }

                    PickerFooter {
                        Layout.fillWidth: true
                        picker: root
                        grid: fileGrid
                    }
                }
            }
        }
    }
}
