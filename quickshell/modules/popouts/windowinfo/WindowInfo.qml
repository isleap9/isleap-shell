import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

Item {
    id: root

    property var client: null
    property real availableHeight: 1080
    property real screenWidth: 1920
    property real screenHeight: 1080

    readonly property real windowAspect: {
        const sw = Math.max(1, Number(root.screenWidth) || 1);
        const sh = Math.max(1, Number(root.screenHeight) || 1);
        const screenRatio = sw / sh;
        const size = root.client?.lastIpcObject?.size;
        if (!size || size.length < 2)
            return screenRatio;
        const w = Number(size[0]);
        const h = Number(size[1]);
        if (!(w > 0 && h > 0))
            return screenRatio;
        return Math.min(screenRatio, w / h);
    }
    readonly property real previewWidth: {
        if (!root.client)
            return 640;
        const avail = Math.max(120, root.implicitHeight - 32 - 44 - 16);
        const raw = Math.round(avail * root.windowAspect + 32);
        const maxWidth = Math.max(320, root.screenWidth - 32 - 500 - 12 - 64);
        return Math.max(240, Math.min(raw, maxWidth));
    }

    implicitHeight: Math.round(availableHeight * 0.7)
    implicitWidth: 16 + root.previewWidth + 12 + 500 + 16

    RowLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        WindowPreview {
            Layout.fillHeight: true
            Layout.preferredWidth: root.previewWidth
            Layout.minimumWidth: 240
            client: root.client
            screenWidth: root.screenWidth
            screenHeight: root.screenHeight
        }

        ColumnLayout {
            Layout.preferredWidth: 500
            Layout.fillHeight: true
            spacing: 12

            StyledRect {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 24
                color: Colors.surface_container
                clip: true

                WindowDetails {
                    anchors.fill: parent
                    client: root.client
                }
            }

            StyledRect {
                Layout.fillWidth: true
                Layout.preferredHeight: actions.implicitHeight
                radius: 24
                color: Colors.surface_container

                WindowActions {
                    id: actions
                    anchors.fill: parent
                    client: root.client
                }
            }
        }
    }
}
