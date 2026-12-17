pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services
import "../../../services/RecorderFormat.js" as RecorderFormat
// Collapsible list of saved screen recordings in ~/Videos/Recordings with
// playback, folder reveal and inline delete confirmation.
ColumnLayout {
    id: root
    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    property bool active: false; property bool expanded: false
    property string pendingDelete: ""; property string deleteTarget: ""
    property bool pendingRefresh: false; property var recordings: []
    readonly property string dir: Quickshell.env("HOME") + "/Videos/Recordings"
    readonly property int rowHeight: 32; readonly property int visibleRows: root.expanded ? 10 : 3
    spacing: 6
    function refresh(): void {
        if (!root.active)
            return;
        if (listProc.running) {
            root.pendingRefresh = true;
            return;
        }
        listProc.output = "";
        listProc.running = true;
    }
    function confirmDelete(path): void {
        if (deleteProc.running)
            return;
        root.pendingDelete = "";
        root.deleteTarget = path;
        deleteProc.running = true;
    }
    onActiveChanged: {
        if (root.active)
            root.refresh();
    }
    onExpandedChanged: {
        if (root.expanded && root.active)
            root.refresh();
    }
    onPendingDeleteChanged: {
        if (root.pendingDelete.length > 0)
            deleteTimer.restart();
        else
            deleteTimer.stop();
    }
    Connections {
        target: Recorder
        function onRunningChanged(): void {
            if (!Recorder.running && root.active)
                root.refresh();
        }
    }
    Timer {
        id: deleteTimer
        interval: 4000
        repeat: false
        onTriggered: root.pendingDelete = ""
    }
    Process {
        id: listProc
        property string output: ""
        command: [
            "find", root.dir, "-maxdepth", "1", "-type", "f",
            "-name", "recording_*.mp4", "-printf", "%f\\n"
        ]
        stdout: StdioCollector {
            onStreamFinished: listProc.output = String(this.text || "")
        }
        onExited: (exitCode, exitStatus) => {
            const names = RecorderFormat.sortRecordingNames(listProc.output);
            root.recordings = names.map(name => ({
                name: name,
                path: root.dir + "/" + name,
                label: RecorderFormat.formatRecordingLabel(name, Units.twelveHourClock)
            }));
            if (root.pendingRefresh && root.active) {
                root.pendingRefresh = false;
                Qt.callLater(root.refresh);
            }
        }
    }
    Process {
        id: deleteProc
        command: ["rm", "-f", "--", root.deleteTarget]
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            root.deleteTarget = "";
            root.refresh();
        }
    }
    Item {
        Layout.fillWidth: true
        implicitHeight: 32
        RowLayout {
            anchors.fill: parent
            spacing: 8
            Text {
                Layout.fillWidth: true
                text: "Recordings"
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
                font.weight: Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
            }
            MaterialIcon {
                icon: root.expanded ? "unfold_less" : "unfold_more"
                size: 20
                color: Colors.on_surface_variant
            }
        }
        StateLayer {
            radius: 10
            hovered: headerMouse.containsMouse
            pressed: headerMouse.pressed
        }
        MouseArea {
            id: headerMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: rows.height
        implicitHeight: rows.height
        visible: root.recordings.length > 0
        ListView {
            id: rows
            width: parent.width - (rows.contentHeight > rows.height ? 12 : 0)
            height: Math.min(rows.contentHeight, root.rowHeight * root.visibleRows)
            clip: true
            interactive: rows.contentHeight > rows.height
            boundsBehavior: Flickable.StopAtBounds
            model: root.recordings
            Behavior on height {
                Anim { type: Anim.DefaultSpatial }
            }
            add: Transition {
                Anim {
                    property: "opacity"
                    from: 0
                    to: 1
                    type: Anim.DefaultEffects
                }
            }
            remove: Transition {
                Anim {
                    property: "opacity"
                    to: 0
                    type: Anim.DefaultEffects
                }
            }
            displaced: Transition {
                Anim {
                    property: "y"
                    type: Anim.DefaultSpatial
                }
            }
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool confirming: root.pendingDelete === modelData.path
                width: rows.width
                height: root.rowHeight
                RowLayout {
                    anchors.fill: parent
                    spacing: 2
                    visible: !row.confirming

                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.label
                        color: Colors.on_surface_variant
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.caption
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                    IconButton {
                        icon: "play_arrow"; diameter: 28; iconSize: 18
                        background: "transparent"; foreground: Colors.on_surface_variant
                        onClicked: Quickshell.execDetached([...(screenCfg.general.apps.playback || []), row.modelData.path])
                    }
                    IconButton {
                        icon: "folder"; diameter: 28; iconSize: 18
                        background: "transparent"; foreground: Colors.on_surface_variant
                        onClicked: Quickshell.execDetached([...(screenCfg.general.apps.explorer || []), root.dir])
                    }
                    IconButton {
                        icon: "delete"; diameter: 28; iconSize: 18
                        background: "transparent"; foreground: Colors.error
                        onClicked: root.pendingDelete = row.modelData.path
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    spacing: 4
                    visible: row.confirming

                    Text {
                        Layout.fillWidth: true
                        text: "Delete this recording?"
                        color: Colors.on_surface
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.caption
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                    PillAction {
                        label: "Cancel"
                        onClicked: root.pendingDelete = ""
                    }
                    PillAction {
                        label: "Delete"
                        background: Colors.error_container
                        foreground: Colors.on_error_container
                        onClicked: root.confirmDelete(row.modelData.path)
                    }
                }
            }
        }

        ScrollBar {
            flickable: rows
            anchors.right: parent.right
            y: rows.y
            width: 14
            height: rows.height
            z: 10
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 32
        visible: root.recordings.length === 0

        Text {
            anchors.centerIn: parent
            text: "No recordings found"
            color: Colors.outline
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
        }
    }

    component PillAction: StyledRect {
        id: action
        property string label: ""; property color foreground: Colors.on_surface
        property color background: Colors.surface_container_highest; signal clicked
        implicitWidth: actionLabel.implicitWidth + 16
        implicitHeight: 24
        radius: 12
        color: action.background

        Text {
            id: actionLabel
            anchors.centerIn: parent
            text: action.label
            color: action.foreground
            font.family: screenTokens.fonts.ui
            font.pixelSize: 11
            font.weight: Font.Medium
        }
        StateLayer {
            radius: 12
            hovered: actionMouse.containsMouse
            pressed: actionMouse.pressed
        }
        MouseArea {
            id: actionMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: action.clicked()
        }
    }
}
