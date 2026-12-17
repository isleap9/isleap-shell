pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.components
import qs.config
import qs.services
import "../../services/NotifRules.js" as NotifRules

// One notification card in the Caelestia style: compact rounded container,
// tonal icon/avatar with badge on the left, title + inline age next to it and
// a one-line body preview. The chevron expands the card to show the app name,
// full body and a row of pill actions (close, notification actions, copy).
StyledRect {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    required property var notification
    property bool expanded: screenCfg.notifications.openExpanded

    readonly property var actions: root.notification
        ? Array.from(root.notification.actions ?? []).filter(action => action.identifier !== "default")
        : []
    readonly property string appName: root.notification ? (root.notification.appName || "") : ""
    readonly property string summary: root.notification
        ? (root.notification.summary || root.notification.appName || "Notification")
        : "Notification"
    readonly property string body: root.notification ? (root.notification.body || "") : ""
    readonly property int urgency: root.notification
        ? root.notification.urgency
        : NotificationUrgency.Normal
    readonly property bool critical: root.urgency === NotificationUrgency.Critical
    readonly property bool hasBody: root.body.length > 0

    readonly property int padding: screenTokens.spacing.md
    readonly property int iconSize: 42
    readonly property int textX: root.iconSize + screenTokens.spacing.md
    readonly property int chevronSize: 24
    readonly property int bodyTopMargin: screenTokens.spacing.xs
    readonly property int actionsHeight: 32
    readonly property int actionsGap: screenTokens.spacing.sm

    property date createdAt: new Date()
    property int ageMins: 0
    readonly property string timeStr: {
        if (root.ageMins < 1)
            return "now";
        const h = Math.floor(root.ageMins / 60);
        const d = Math.floor(h / 24);
        if (d > 0)
            return d + "d";
        if (h > 0)
            return h + "h";
        return root.ageMins + "m";
    }

    readonly property real collapsedHeight: summaryRow.implicitHeight
        + (root.hasBody ? bodyItem.implicitHeight : 0)
    readonly property real expandedHeight: appRow.implicitHeight
        + screenTokens.spacing.xs
        + summaryRow.implicitHeight
        + root.bodyTopMargin
        + bodyItem.implicitHeight
        + root.actionsGap
        + root.actionsHeight

    signal closeRequested(bool dismissNotification)

    implicitHeight: Math.max(root.iconSize, root.expanded ? root.expandedHeight : root.collapsedHeight)
        + root.padding * 2
    height: implicitHeight
    radius: screenTokens.radii.medium
    color: root.critical ? Colors.secondary_container : Colors.surface_container
    antialiasing: true

    Behavior on implicitHeight {
        Anim {
            type: Anim.DefaultSpatial
        }
    }

    Behavior on color {
        CAnim {}
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.ageMins = Math.max(0, Math.floor((Date.now() - root.createdAt.getTime()) / 60000))
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) {
                root.closeRequested(true);
                return;
            }
            const action = NotifRules.actionClickAction(root.actions, screenCfg.notifications.actionOnClick, "left");
            if (action && typeof action.invoke === "function")
                action.invoke();
        }
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.padding

        readonly property real textWidth: Math.max(0, width - root.textX)
        readonly property real chevronX: width - root.chevronSize

        NotificationIcon {
            id: icon
            x: 0
            y: 0
            width: root.iconSize
            height: root.iconSize
            diameter: root.iconSize
            notification: root.notification
        }

        // ---- expanded app-name row ------------------------------------------
        Row {
            id: appRow
            x: root.textX
            y: 0
            width: Math.max(0, inner.chevronX - root.textX - screenTokens.spacing.sm)
            spacing: screenTokens.spacing.sm
            opacity: root.expanded ? 1 : 0
            visible: opacity > 0.001

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            Text {
                id: appNameText
                width: Math.min(implicitWidth, Math.max(0, appRow.width - appTimeRow.width - appRow.spacing * 2))
                text: root.appName
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                font.weight: Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
                textFormat: Text.PlainText
            }

            Row {
                id: appTimeRow
                spacing: screenTokens.spacing.sm

                Text {
                    text: "•"
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                }

                Text {
                    text: root.timeStr
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                }
            }
        }

        // ---- title row (collapsed: title + age, expanded: title only) -------
        Row {
            id: summaryRow
            x: root.textX
            y: root.expanded ? appRow.height + screenTokens.spacing.xs : 0
            width: Math.max(0, inner.chevronX - root.textX - screenTokens.spacing.sm)
            spacing: screenTokens.spacing.sm

            Behavior on y {
                Anim {
                    type: Anim.DefaultSpatial
                }
            }

            Text {
                id: summaryText
                width: {
                    const reserved = root.expanded ? 0 : summaryTimeBlock.width + summaryRow.spacing * 2;
                    return Math.min(implicitWidth, Math.max(0, summaryRow.width - reserved));
                }
                text: root.summary
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body + 1
                font.weight: Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
                textFormat: Text.PlainText
            }

            Row {
                id: summaryTimeBlock
                visible: !root.expanded
                spacing: screenTokens.spacing.sm

                Text {
                    text: "•"
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                }

                Text {
                    text: root.timeStr
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                }
            }
        }

        // ---- body preview / expanded body ----------------------------------
        NotifBody {
            id: bodyItem

            x: root.textX
            y: summaryRow.y + summaryRow.height + (root.expanded ? root.bodyTopMargin : 0)
            width: Math.max(0, inner.textWidth - root.chevronSize - screenTokens.spacing.sm)
            body: root.body
            expanded: root.expanded

            onLinkActivated: link => {
                if (!root.expanded)
                    return;
                Qt.openUrlExternally(link);
                root.closeRequested(false);
            }
        }

        // ---- expanded action pills ------------------------------------------
        NotifActionRow {
            id: actionsRow
            x: root.textX
            y: bodyItem.y + bodyItem.implicitHeight + root.actionsGap
            width: bodyItem.width
            expanded: root.expanded
            actions: root.actions
            body: root.body
            onCloseRequested: dismiss => root.closeRequested(dismiss)
        }

        // ---- expand / collapse chevron --------------------------------------
        Item {
            id: expandButton
            x: inner.chevronX
            y: -screenTokens.spacing.xs
            width: root.chevronSize
            height: root.chevronSize

            MaterialIcon {
                anchors.centerIn: parent
                icon: "expand_more"
                size: 22
                color: Colors.on_surface
                rotation: root.expanded ? 180 : 0

                Behavior on rotation {
                    Anim {
                        type: Anim.DefaultSpatial
                    }
                }
            }

            StateLayer {
                radius: root.chevronSize / 2
                hovered: expandMouse.containsMouse
                pressed: expandMouse.pressed
            }

            MouseArea {
                id: expandMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.expanded = !root.expanded
            }
        }
    }

}
