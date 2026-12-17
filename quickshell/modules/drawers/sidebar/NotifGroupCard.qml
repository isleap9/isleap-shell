import QtQuick
import Quickshell
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.components
import qs.config
import qs.services
import "../../../services/NotifGrouping.js" as NotifGrouping

// One app group card in the notification sidebar: header with the app's
// latest notification avatar, name, age and count pill, followed by preview
// rows (groupPreviewNum when collapsed, all when expanded). Right click or a
// vertical drag toggles persistent expansion, while middle click or a
// horizontal swipe clears the group in batches.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    required property string appName

    readonly property var notifs: NotifGrouping.activeNotifs(Notifs.entries, root.appName)
    readonly property int urgency: NotifGrouping.groupUrgency(root.notifs)
    readonly property bool critical: root.urgency === NotificationUrgency.Critical
    readonly property bool expanded: SidebarState.expandedNotifs.indexOf(root.appName) !== -1
    readonly property var preview: NotifGrouping.previewSlice(root.notifs, root.expanded, screenCfg.notifications.groupPreviewNum)
    readonly property string latestTime: root.notifs.length > 0 ? root.notifs[0].timeStr : ""

    property real pressY: 0
    property int pressButton: Qt.NoButton
    property bool expandHandled: false

    implicitHeight: content.implicitHeight + 24
    height: implicitHeight

    Behavior on implicitHeight {
        Anim {
            type: Anim.DefaultSpatial
        }
    }

    StyledRect {
        anchors.fill: parent
        radius: screenTokens.radii.card
        color: root.critical ? Colors.secondary_container : Colors.surface_container_high
        antialiasing: true
    }

    MouseArea {
        id: groupMouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        drag.target: root
        drag.axis: Drag.XAxis
        drag.threshold: 8

        onPressed: mouse => {
            snapAnim.stop();
            root.pressY = mouse.y;
            root.pressButton = mouse.button;
            root.expandHandled = false;
        }

        onPositionChanged: mouse => {
            if (root.pressButton !== Qt.LeftButton || root.expandHandled)
                return;
            const dy = mouse.y - root.pressY;
            if (Math.abs(dy) >= screenCfg.notifications.expandThreshold) {
                root.expandHandled = true;
                root.setExpanded(dy > 0);
            }
        }

        onReleased: {
            if (root.pressButton === Qt.LeftButton && root.width > 0
                    && Math.abs(root.x) >= root.width * screenCfg.notifications.clearThreshold) {
                root.clearGroup();
                root.x = 0;
            } else if (root.x !== 0) {
                snapAnim.restart();
            }
            root.pressButton = Qt.NoButton;
        }

        onCanceled: {
            if (root.x !== 0)
                snapAnim.restart();
            root.pressButton = Qt.NoButton;
        }

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.toggleExpand();
            else if (mouse.button === Qt.MiddleButton)
                root.clearGroup();
        }
    }

    Anim {
        id: snapAnim
        target: root
        property: "x"
        to: 0
        type: Anim.DefaultSpatial
    }

    Timer {
        id: clearTimer
        interval: 15
        repeat: true
        onTriggered: root.clearBatch()
    }

    Column {
        id: content
        x: 12
        y: 12
        width: Math.max(0, root.width - 24)
        spacing: 8

        RowLayout {
            width: content.width
            spacing: 10

            NotificationIcon {
                Layout.preferredWidth: 42
                Layout.preferredHeight: 42
                Layout.alignment: Qt.AlignVCenter
                diameter: 42
                notification: root.notifs.length > 0 ? root.notifs[0] : null
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: root.appName
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.secondary
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    textFormat: Text.PlainText
                }

                Text {
                    Layout.fillWidth: true
                    text: root.latestTime
                    color: Colors.outline
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    textFormat: Text.PlainText
                }
            }

            StyledRect {
                Layout.preferredWidth: countPill.implicitWidth + 16
                Layout.preferredHeight: 28
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: countPill.implicitWidth + 16
                implicitHeight: 28
                radius: 14
                color: root.critical ? Colors.error : Colors.surface_container_highest
                antialiasing: true

                RowLayout {
                    id: countPill
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        text: root.notifs.length
                        color: root.critical ? Colors.on_error : Colors.on_surface
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.caption
                        font.weight: Font.Medium
                    }

                    MaterialIcon {
                        icon: "expand_more"
                        size: 18
                        color: root.critical ? Colors.on_error : Colors.on_surface_variant
                        rotation: root.expanded ? 180 : 0

                        Behavior on rotation {
                            Anim {
                                type: Anim.DefaultSpatial
                            }
                        }
                    }
                }
            }
        }

        Repeater {
            model: root.preview

            delegate: NotifRow {
                required property var modelData

                width: content.width
                entry: modelData
                detailed: root.expanded
            }
        }
    }

    function setExpanded(expand: bool): void {
        const current = [...SidebarState.expandedNotifs];
        const has = current.indexOf(root.appName) !== -1;
        if (expand === has)
            return;
        SidebarState.expandedNotifs = expand
            ? [...current, root.appName]
            : current.filter(name => name !== root.appName);
    }

    function toggleExpand(): void {
        root.setExpanded(!root.expanded);
    }

    function pruneExpanded(): void {
        if (SidebarState.expandedNotifs.indexOf(root.appName) === -1)
            return;
        SidebarState.expandedNotifs = [...SidebarState.expandedNotifs].filter(name => name !== root.appName);
    }

    function clearBatch(): void {
        const targets = NotifGrouping.clearTargets(Notifs.entries, root.appName, 30);
        if (targets.length === 0) {
            clearTimer.stop();
            return;
        }
        for (const entry of targets) {
            if (entry && typeof entry.close === "function")
                entry.close();
        }
        if (NotifGrouping.clearTargets(Notifs.entries, root.appName, 1).length === 0)
            clearTimer.stop();
    }

    function clearGroup(): void {
        root.x = 0;
        root.clearBatch();
        if (NotifGrouping.clearTargets(Notifs.entries, root.appName, 1).length > 0)
            clearTimer.restart();
    }

    onNotifsChanged: {
        if (root.notifs.length === 0)
            root.pruneExpanded();
    }

    Component.onDestruction: {
        clearTimer.stop();
        if (NotifGrouping.activeNotifs(Notifs.entries, root.appName).length === 0)
            root.pruneExpanded();
    }
}
