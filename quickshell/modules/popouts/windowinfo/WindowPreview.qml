import QtQuick
import Quickshell
import QtQuick.Layouts
import Quickshell.Wayland
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services

Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var client: null
    property real screenWidth: 1920
    property real screenHeight: 1080

    readonly property bool hasClient: !!(root.client && root.client.wayland)
    readonly property var ipc: root.client && root.client.lastIpcObject ? root.client.lastIpcObject : ({})
    readonly property real previewHeight: Math.max(1, root.height - 44)
    readonly property real windowAspect: {
        const sw = Math.max(1, Number(root.screenWidth) || 1);
        const sh = Math.max(1, Number(root.screenHeight) || 1);
        const screenRatio = sw / sh;
        const size = root.ipc.size;
        if (!size || size.length < 2)
            return screenRatio;
        const w = Number(size[0]);
        const h = Number(size[1]);
        if (!(w > 0 && h > 0))
            return screenRatio;
        return Math.min(screenRatio, w / h);
    }
    readonly property var constraint: Qt.size(Math.max(1, root.previewHeight * root.windowAspect), root.previewHeight)

    Item {
        id: previewArea

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: caption.top
        anchors.bottomMargin: 8

        StyledRect {
            anchors.fill: parent
            visible: !root.hasClient
            radius: 16
            color: Colors.surface_container
        }

        ColumnLayout {
            anchors.centerIn: parent
            visible: !root.hasClient
            spacing: 4

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                icon: "web_asset_off"
                size: 72
                color: Colors.outline
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "No active client"
                color: Colors.outline
                font.family: screenTokens.fonts.ui
                font.pixelSize: 28
                font.weight: screenTokens.fonts.weightMedium
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Try switching to a window"
                color: Colors.outline
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
            }
        }

        ClippingWrapperRectangle {
            anchors.centerIn: parent
            visible: root.hasClient
            width: Math.min(parent.width, view.implicitWidth)
            height: Math.min(parent.height, view.implicitHeight)
            radius: 16
            color: Colors.surface_container

            ScreencopyView {
                id: view
                anchors.centerIn: parent
                captureSource: root.client?.wayland ?? null
                live: visible
                constraintSize: root.constraint
            }
        }
    }

    Text {
        id: caption

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
        text: {
            const client = root.client;
            if (!client)
                return "No active client";
            const mon = client.monitor;
            const at = root.ipc.at;
            const x = at?.[0] ?? -1;
            const y = at?.[1] ?? -1;
            return client.title + " on monitor " + (mon?.name ?? "?") + " at " + x + ", " + y;
        }
    }
}
