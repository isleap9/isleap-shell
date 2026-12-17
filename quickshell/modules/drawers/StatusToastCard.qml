import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// One status-toast card from Toaster: tonal container with an icon tile,
// title and message; clicking closes it and hovering locks its timer.
StyledRect {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    required property var entry

    readonly property string toastType: root.entry && root.entry.type
        ? String(root.entry.type)
        : "info"
    readonly property string titleText: root.entry && root.entry.title != null
        ? String(root.entry.title)
        : ""
    readonly property string messageText: root.entry && root.entry.message != null
        ? String(root.entry.message)
        : ""
    readonly property string fallbackIcon: {
        switch (root.toastType) {
        case "success":
            return "check_circle";
        case "warning":
            return "warning";
        case "error":
            return "error";
        default:
            return "info";
        }
    }
    readonly property string iconName: root.entry && root.entry.icon
        ? String(root.entry.icon)
        : root.fallbackIcon
    readonly property color containerColor: {
        switch (root.toastType) {
        case "success":
            return Colors.tertiary_container;
        case "warning":
            return Colors.secondary_container;
        case "error":
            return Colors.error_container;
        default:
            return Colors.surface_container_high;
        }
    }
    readonly property color contentColor: {
        switch (root.toastType) {
        case "success":
            return Colors.on_tertiary_container;
        case "warning":
            return Colors.on_secondary_container;
        case "error":
            return Colors.on_error_container;
        default:
            return Colors.on_surface;
        }
    }
    readonly property color messageColor: {
        switch (root.toastType) {
        case "success":
            return Colors.on_tertiary_container;
        case "warning":
            return Colors.on_secondary_container;
        case "error":
            return Colors.on_error_container;
        default:
            return Colors.on_surface_variant;
        }
    }
    readonly property color borderColor: {
        switch (root.toastType) {
        case "success":
            return Qt.alpha(Colors.tertiary, 0.3);
        case "warning":
            return Qt.alpha(Colors.secondary, 0.3);
        case "error":
            return Qt.alpha(Colors.error, 0.3);
        default:
            return Qt.alpha(Colors.outline_variant, 0.3);
        }
    }

    property bool locked: false

    implicitHeight: content.implicitHeight + 24
    height: implicitHeight
    radius: screenTokens.radii.medium
    color: root.containerColor
    border.width: 1
    border.color: root.borderColor
    antialiasing: true

    Behavior on border.color {
        CAnim {}
    }

    RowLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 12

        StyledRect {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 40
            implicitHeight: 40
            radius: 12
            color: Qt.alpha(root.contentColor, 0.16)

            MaterialIcon {
                anchors.centerIn: parent
                icon: root.iconName
                size: 22
                color: root.contentColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: root.titleText
                color: root.contentColor
                font.family: root.screenTokens.fonts.ui
                font.pixelSize: root.screenTokens.fonts.body
                font.weight: Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
                textFormat: Text.PlainText
            }

            Text {
                Layout.fillWidth: true
                visible: root.messageText.length > 0
                text: root.messageText
                color: root.messageColor
                font.family: root.screenTokens.fonts.ui
                font.pixelSize: root.screenTokens.fonts.secondary
                elide: Text.ElideRight
                maximumLineCount: 1
                textFormat: Text.PlainText
            }
        }
    }

    HoverHandler {
        id: hoverHandler

        onHoveredChanged: {
            if (!root.entry)
                return;
            if (hovered) {
                if (typeof root.entry.lock === "function") {
                    root.entry.lock(root);
                    root.locked = true;
                }
            } else if (root.locked) {
                if (typeof root.entry.unlock === "function")
                    root.entry.unlock(root);
                root.locked = false;
            }
        }
    }

    StateLayer {
        radius: root.radius
        hovered: clickArea.containsMouse
        pressed: clickArea.pressed
    }

    MouseArea {
        id: clickArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.entry && typeof root.entry.close === "function")
                root.entry.close();
        }
    }

    Component.onDestruction: {
        if (root.locked && root.entry && typeof root.entry.unlock === "function")
            root.entry.unlock(root);
    }
}
