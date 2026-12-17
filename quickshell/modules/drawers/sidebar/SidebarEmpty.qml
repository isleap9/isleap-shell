import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services

// Empty sidebar state: an optional configured image (falling back to the
// notifications icon while unset, missing or not ready) above an
// "All up to date!" message.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    readonly property string rawPath: String(screenCfg.paths.noNotifsPic ?? "").trim()
    readonly property string resolvedPath: {
        if (root.rawPath.length === 0)
            return "";
        if (root.rawPath.startsWith("file://")) {
            const rest = root.rawPath.slice(7);
            try {
                return decodeURI(rest);
            } catch (error) {
                return rest;
            }
        }
        if (root.rawPath === "~")
            return Quickshell.env("HOME");
        if (root.rawPath.startsWith("~/"))
            return Quickshell.env("HOME") + root.rawPath.slice(1);
        if (root.rawPath.startsWith("/"))
            return root.rawPath;
        return "";
    }
    readonly property string imageSource: root.fileReady && root.rawPath.length > 0
        ? (root.rawPath.startsWith("file://")
            ? root.rawPath
            : "file://" + encodeURI(root.resolvedPath))
        : ""

    property bool fileReady: false

    onResolvedPathChanged: root.fileReady = false

    implicitWidth: 160
    implicitHeight: column.implicitHeight
    width: implicitWidth
    height: implicitHeight

    FileView {
        id: probe
        path: root.resolvedPath
        preload: true
        blockLoading: true
        watchChanges: false
        printErrors: false
        onLoaded: root.fileReady = true
        onLoadFailed: error => {
            root.fileReady = false;
        }
    }

    Column {
        id: column
        width: parent.width
        spacing: 12

        Item {
            width: column.width
            height: 120

            Image {
                id: emptyImage
                anchors.centerIn: parent
                width: 120
                height: 120
                source: root.imageSource
                sourceSize: Qt.size(240, 240)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                opacity: 0.85
                visible: status === Image.Ready
            }

            MaterialIcon {
                anchors.centerIn: parent
                icon: "notifications_none"
                size: 56
                color: Colors.outline_variant
                visible: emptyImage.status !== Image.Ready
            }
        }

        Text {
            width: column.width
            text: "All up to date!"
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.body
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
