import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../../../services/NotifGrouping.js" as NotifGrouping

// Grouped notification sidebar content, filling the sidebar drawer card.
// Shows a header with the active notification count, the grouped app cards
// (or the empty state) and a floating clear-all button that sweeps groups in
// batches while the drawer is active.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property bool active: false
    property var groups: []

    readonly property int count: Notifs.count

    implicitWidth: 406

    onActiveChanged: {
        if (!root.active)
            clearTimer.stop();
    }

    Connections {
        target: Notifs

        function onEntriesChanged(): void {
            root.refreshGroups();
        }

        function onCountChanged(): void {
            root.refreshGroups();
        }
    }

    Component.onCompleted: {
        root.refreshGroups();
    }

    Component.onDestruction: {
        clearTimer.stop();
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                id: countText
                visible: root.count > 0
                opacity: root.count > 0 ? 1 : 0
                text: root.count
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.pageTitle
                font.weight: Font.Medium

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
            }

            Text {
                id: titleText
                text: root.count > 0 ? "notifications" : "Notifications"
                color: Colors.outline
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.sectionTitle
                font.weight: Font.Medium
                Layout.alignment: Qt.AlignVCenter
            }

            Item {
                Layout.fillWidth: true
            }
        }

        Item {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: list
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.rightMargin: 14
                clip: true
                spacing: 8
                boundsBehavior: Flickable.StopAtBounds
                interactive: root.active && contentHeight > height
                model: root.groups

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
                        from: 1
                        to: 0
                        type: Anim.DefaultEffects
                    }
                }
                move: Transition {
                    Anim {
                        property: "y"
                        type: Anim.DefaultSpatial
                    }
                    Anim {
                        property: "opacity"
                        to: 1
                        type: Anim.DefaultEffects
                    }
                }
                displaced: Transition {
                    Anim {
                        property: "y"
                        type: Anim.DefaultSpatial
                    }
                    Anim {
                        property: "opacity"
                        to: 1
                        type: Anim.DefaultEffects
                    }
                }

                delegate: NotifGroupCard {
                    required property var modelData

                    width: list.width
                    appName: modelData.app
                }
            }

            ScrollBar {
                flickable: list
                anchors.right: parent.right
                y: list.y
                width: 14
                height: list.height
                z: 10
            }

            SidebarEmpty {
                anchors.centerIn: parent
                visible: root.count === 0
            }

            StyledRect {
                id: clearButton
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: 4
                anchors.bottomMargin: 4
                width: 44
                height: 44
                radius: 22
                color: Colors.surface_container_highest
                border.width: 1
                border.color: Colors.outline_variant
                visible: root.count > 0
                opacity: root.active ? 1 : 0.7
                antialiasing: true

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: "clear_all"
                    size: 22
                    color: Colors.on_surface_variant
                }

                StateLayer {
                    radius: clearButton.radius
                    hovered: clearMouse.containsMouse
                    pressed: clearMouse.pressed
                }

                MouseArea {
                    id: clearMouse
                    anchors.fill: parent
                    enabled: root.active && root.count > 0
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.startClearAll()
                }
            }
        }
    }

    Timer {
        id: clearTimer
        interval: Math.max(15, Math.min(80, 70 - 12 * Math.log(Math.max(1, root.count))))
        repeat: true
        onTriggered: root.clearBatch()
    }

    function refreshGroups(): void {
        root.groups = NotifGrouping.groupByApp(Notifs.entries);
    }

    function clearBatch(): void {
        const groups = NotifGrouping.groupByApp(Notifs.entries);
        if (!groups || groups.length === 0) {
            clearTimer.stop();
            return;
        }
        const targets = NotifGrouping.clearTargets(Notifs.entries, groups[0].app, 30);
        if (targets.length === 0) {
            clearTimer.stop();
            return;
        }
        for (const entry of targets) {
            if (entry && typeof entry.close === "function")
                entry.close();
        }
        if (NotifGrouping.groupByApp(Notifs.entries).length === 0)
            clearTimer.stop();
    }

    function startClearAll(): void {
        if (!root.active || root.count === 0)
            return;
        root.clearBatch();
        if (NotifGrouping.groupByApp(Notifs.entries).length > 0)
            clearTimer.restart();
    }
}
