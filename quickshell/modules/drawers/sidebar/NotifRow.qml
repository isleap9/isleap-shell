import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.components as Components
import qs.config
import qs.services

// One notification inside a sidebar app group. Collapsed rows show the
// summary plus a single-line body preview; detailed rows wrap the full body
// (markdown links open externally and close the sidebar), show the age and
// expose the action pills. Entries stay locked while mounted so close
// animations can finish before the coordinator removes them.
Components.StyledRect {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    required property var entry
    property bool detailed: false

    readonly property string summaryText: root.entry && root.entry.summary != null
        ? String(root.entry.summary)
        : ""
    readonly property string bodyText: root.entry && root.entry.body != null
        ? String(root.entry.body)
        : ""
    readonly property string timeText: root.entry && root.entry.timeStr != null
        ? String(root.entry.timeStr)
        : ""
    readonly property bool hasBody: root.bodyText.length > 0
    readonly property bool markdown: /[<*_`#\[\]]/.test(root.bodyText)
    readonly property bool critical: !!root.entry && root.entry.urgency === NotificationUrgency.Critical

    implicitHeight: column.implicitHeight + 20
    height: implicitHeight
    radius: screenTokens.radii.medium
    color: root.detailed
        ? (root.critical ? Colors.secondary_container : Colors.surface_container)
        : "transparent"
    antialiasing: true

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton
        onClicked: {
            if (root.entry && typeof root.entry.close === "function")
                root.entry.close();
        }
    }

    Column {
        id: column
        x: 10
        y: 10
        width: Math.max(0, root.width - 20)
        spacing: 4

        Row {
            id: summaryRow
            width: column.width
            spacing: 8

            Text {
                id: summaryLabel
                width: root.detailed
                    ? Math.max(0, summaryRow.width - timeLabel.implicitWidth - summaryRow.spacing)
                    : summaryRow.width
                text: root.summaryText
                color: root.critical ? Colors.on_secondary_container : Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
                font.weight: Font.Medium
                wrapMode: root.detailed ? Text.WrapAtWordBoundaryOrAnywhere : Text.NoWrap
                maximumLineCount: root.detailed ? 3 : 1
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            Text {
                id: timeLabel
                visible: root.detailed
                text: root.timeText
                color: Colors.outline
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
            }
        }

        Text {
            width: column.width
            visible: !root.detailed && root.hasBody
            text: root.bodyText
            color: Colors.outline
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
            elide: Text.ElideRight
            maximumLineCount: 1
            textFormat: Text.PlainText
        }

        Text {
            width: column.width
            visible: root.detailed && root.hasBody
            text: root.bodyText
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            textFormat: root.markdown ? Text.MarkdownText : Text.PlainText
            linkColor: Colors.primary
            onLinkActivated: link => {
                Qt.openUrlExternally(link);
                Drawers.close();
            }
        }

        NotifActionRow {
            visible: root.detailed
            width: column.width
            entry: root.entry
        }
    }

    Component.onCompleted: {
        if (root.entry && typeof root.entry.lock === "function")
            root.entry.lock(root);
    }

    Component.onDestruction: {
        if (root.entry && typeof root.entry.unlock === "function")
            root.entry.unlock(root);
    }
}
