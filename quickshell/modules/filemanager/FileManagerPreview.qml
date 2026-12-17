import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services
import "FmFormat.js" as Fmt

// Right-hand details panel: image or text preview, metadata rows for a single
// item and a selection summary when several items are selected.
StyledRect {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var entry: null
    property int selectedCount: 0
    property real selectedSize: 0

    readonly property bool multi: root.selectedCount > 1
    readonly property bool hasEntry: !root.multi && root.entry !== null && root.entry !== undefined
    readonly property bool textKind: root.hasEntry && !root.entry.isDir && Fmt.isTextKind(root.entry.kind, root.entry.mime)
    readonly property bool imageKind: root.hasEntry && root.entry.kind === "image" && !root.entry.broken

    property string previewText: ""
    property bool previewBinary: false
    property bool previewTruncated: false
    property string previewError: ""
    property int readSeq: 0

    color: Colors.surface_container_high
    radius: 20
    clip: true

    onEntryChanged: root.schedulePreview()
    onMultiChanged: root.schedulePreview()
    Component.onCompleted: root.schedulePreview()

    function resetPreview(): void {
        root.readSeq += 1;
        if (textProc.running)
            textProc.running = false;
        root.previewText = "";
        root.previewBinary = false;
        root.previewTruncated = false;
        root.previewError = "";
    }

    function schedulePreview(): void {
        root.resetPreview();
        const entry = root.entry;
        if (root.multi || !entry || entry.isDir || !Fmt.isTextKind(entry.kind, entry.mime))
            return;
        root.readSeq += 1;
        textProc.seq = root.readSeq;
        textProc.output = "";
        textProc.command = ["python3", FileManager.helperPath, "readtext", entry.path, "32768"];
        textProc.running = true;
    }

    Text {
        x: 16
        y: 14
        text: root.multi ? "Selection" : "Details"
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.caption
        font.weight: Font.Medium
    }

    Flickable {
        id: flick
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.leftMargin: 14
        anchors.rightMargin: 10
        anchors.topMargin: 38
        anchors.bottomMargin: 12
        clip: true
        contentWidth: width
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height

        Column {
            id: column
            width: flick.width - 4
            spacing: 12

            // ---- Multi-selection summary ----------------------------------
            Item {
                visible: root.multi
                width: parent.width
                height: visible ? multiColumn.implicitHeight + 24 : 0

                Column {
                    id: multiColumn
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 16
                    width: parent.width
                    spacing: 8

                    StyledRect {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 76
                        height: 76
                        radius: 38
                        color: Colors.secondary_container

                        MaterialIcon {
                            anchors.centerIn: parent
                            icon: "checklist"
                            size: 36
                            color: Colors.on_secondary_container
                        }
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: Fmt.itemCount(root.selectedCount) + " selected"
                        color: Colors.on_surface
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: 16
                        font.weight: Font.Medium
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: Fmt.formatSize(root.selectedSize) + " total"
                        color: Colors.on_surface_variant
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.secondary
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: "Use the toolbar to copy, cut, move to Trash or delete the selection."
                        color: Colors.on_surface_variant
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.caption
                    }
                }
            }

            // ---- Empty state ----------------------------------------------
            Item {
                visible: !root.multi && !root.hasEntry
                width: parent.width
                height: visible ? emptyColumn.implicitHeight + 24 : 0

                Column {
                    id: emptyColumn
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 16
                    width: parent.width
                    spacing: 8

                    StyledRect {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 76
                        height: 76
                        radius: 38
                        color: Colors.surface_container_highest

                        MaterialIcon {
                            anchors.centerIn: parent
                            icon: "preview"
                            size: 34
                            color: Colors.on_surface_variant
                        }
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: "Nothing selected"
                        color: Colors.on_surface
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: 15
                        font.weight: Font.Medium
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: "Pick an item to see a preview and its details."
                        color: Colors.on_surface_variant
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.caption
                    }
                }
            }

            // ---- Single item ----------------------------------------------
            StyledRect {
                visible: root.hasEntry
                width: parent.width
                height: 176
                radius: 14
                color: Colors.surface_container_highest
                clip: true

                RoundedImage {
                    id: imagePreview

                    anchors.fill: parent
                    anchors.margins: root.imageKind ? 6 : 0
                    visible: root.imageKind
                    radius: 10
                    source: root.imageKind ? Fmt.fileUrl(root.entry.path) : ""
                    sourceSize: Qt.size(560, 360)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: !root.imageKind
                        || imagePreview.status === Image.Error
                        || imagePreview.status === Image.Null
                    icon: root.hasEntry
                        ? Fmt.kindIcon(root.entry.kind, root.entry.isDir, root.entry.isSymlink, root.entry.broken)
                        : "draft"
                    size: 54
                    color: root.hasEntry && root.entry.broken
                        ? Colors.error
                        : root.hasEntry && root.entry.isDir ? Colors.primary : Colors.on_surface_variant
                }

                // Text preview replaces the icon area when a text file is loaded.
                Item {
                    anchors.fill: parent
                    visible: root.textKind

                    StyledRect {
                        anchors.fill: parent
                        color: Colors.surface_container_lowest
                        radius: 14
                    }

                    Text {
                        anchors.centerIn: parent
                        width: parent.width - 28
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        visible: root.previewError.length > 0 || root.previewBinary || root.previewText.length === 0
                        text: {
                            if (root.previewError.length > 0)
                                return root.previewError;
                            if (root.previewBinary)
                                return "No text preview for this file.";
                            return "Loading preview…";
                        }
                        color: Colors.on_surface_variant
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.caption
                    }

                    Flickable {
                        id: textFlick
                        anchors.fill: parent
                        anchors.margins: 10
                        visible: root.previewText.length > 0 && !root.previewBinary && root.previewError.length === 0
                        clip: true
                        contentWidth: width
                        contentHeight: codeText.height
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.VerticalFlick

                        TextEdit {
                            id: codeText
                            width: textFlick.width
                            height: contentHeight
                            readOnly: true
                            selectByMouse: true
                            text: root.previewText
                            wrapMode: TextEdit.Wrap
                            selectionColor: Colors.primary
                            selectedTextColor: Colors.on_primary
                            color: Colors.on_surface
                            font.family: screenTokens.fonts.mono
                            font.pixelSize: 11
                        }
                    }
                }
            }

            Text {
                visible: root.hasEntry
                width: parent.width
                text: root.hasEntry ? root.entry.name : ""
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: 16
                font.weight: Font.Medium
                wrapMode: Text.Wrap
                elide: Text.ElideRight
                maximumLineCount: 2
            }

            Column {
                visible: root.hasEntry
                width: parent.width
                spacing: 7

                InfoRow {
                    width: parent.width
                    label: "Type"
                    value: root.hasEntry
                        ? Fmt.kindLabel(root.entry.kind, root.entry.isDir) + (root.entry.isSymlink ? " · symbolic link" : "")
                        : ""
                }
                InfoRow {
                    width: parent.width
                    label: "Size"
                    value: !root.hasEntry ? "" : root.entry.isDir ? "—" : Fmt.formatSize(root.entry.size)
                }
                InfoRow {
                    width: parent.width
                    label: "Modified"
                    value: root.hasEntry ? Fmt.formatDate(root.entry.mtime) : ""
                }
                InfoRow {
                    width: parent.width
                    label: "Permissions"
                    value: root.hasEntry ? root.entry.mode : ""
                }
                InfoRow {
                    width: parent.width
                    label: "Location"
                    value: root.hasEntry ? Fmt.dirname(root.entry.path) : ""
                }
                InfoRow {
                    visible: root.hasEntry && root.entry.isSymlink && root.entry.linkTarget.length > 0
                    width: parent.width
                    label: "Link target"
                    value: root.hasEntry ? root.entry.linkTarget : ""
                }
                InfoRow {
                    visible: root.hasEntry && root.entry.mime.length > 0
                    width: parent.width
                    label: "MIME type"
                    value: root.hasEntry ? root.entry.mime : ""
                }
            }

            Text {
                visible: root.hasEntry && root.textKind && root.previewTruncated && !root.previewBinary
                width: parent.width
                text: "Showing the first 32 KB of the file."
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
            }
        }
    }

    component InfoRow: Item {
        id: infoRow

        property string label: ""
        property string value: ""

        implicitHeight: Math.max(18, valueText.paintedHeight)
        height: implicitHeight

        Text {
            width: 74
            anchors.top: parent.top
            text: infoRow.label
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.caption
        }

        Text {
            id: valueText
            x: 78
            width: parent.width - 78
            anchors.top: parent.top
            text: infoRow.value
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.caption
            wrapMode: Text.WrapAnywhere
            lineHeight: 1.05
        }
    }

    Process {
        id: textProc

        command: []
        property string output: ""
        property int seq: 0

        stdout: StdioCollector {
            onStreamFinished: textProc.output = String(this.text || "")
        }
        onExited: (exitCode, exitStatus) => {
            if (textProc.seq !== root.readSeq)
                return;
            let data = null;
            try {
                data = JSON.parse(textProc.output);
            } catch (error) {
                data = null;
            }
            if (!data || !data.ok) {
                root.previewError = (data && data.error) ? data.error : "Preview unavailable.";
                return;
            }
            root.previewBinary = !!data.binary;
            root.previewTruncated = !!data.truncated;
            root.previewText = data.binary ? "" : String(data.text || "");
        }
    }
}
