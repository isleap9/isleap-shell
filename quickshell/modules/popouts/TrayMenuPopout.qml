import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services
import "../../services/PopoutHelpers.js" as Helpers

ColumnLayout {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var stack: []
    // Keep the last shown tray item/menu while the popout fades out: Popouts.close()
    // clears Popouts.trayItem immediately, and following that would empty the menu
    // and collapse the card before the closing animation can play.
    property var heldItem: null

    readonly property var trayItem: root.heldItem
    readonly property var currentMenu: root.stack.length > 0
        ? root.stack[root.stack.length - 1]
        : (root.heldItem ? root.heldItem.menu : null)

    spacing: 4
    implicitWidth: 300

    function popSubmenu(): void {
        if (root.stack.length === 0)
            return;
        root.stack = root.stack.slice(0, -1);
        Popouts.setTrayDepth(root.stack.length);
    }

    function handleEscape(): bool {
        if (root.stack.length > 0) {
            root.popSubmenu();
            return true;
        }
        return false;
    }

    function handleBackspace(): bool {
        if (root.stack.length > 0) {
            root.popSubmenu();
            return true;
        }
        return false;
    }

    function scheduleEmptyCheck(): void {
        emptyCheckTimer.restart();
    }

    function checkEmptyNow(): void {
        if (!Helpers.hasMenuEntries(opener.children))
            Popouts.close();
    }

    Component.onCompleted: {
        if (Popouts.currentName === "traymenu" && Popouts.trayItem)
            root.heldItem = Popouts.trayItem;
        root.scheduleEmptyCheck();
    }

    Timer {
        id: emptyCheckTimer
        interval: 150
        repeat: false
        onTriggered: root.checkEmptyNow()
    }

    Connections {
        target: Popouts

        function onTrayItemChanged() {
            if (Popouts.currentName !== "traymenu" || !Popouts.trayItem)
                return;
            if (root.heldItem !== Popouts.trayItem) {
                root.heldItem = Popouts.trayItem;
                root.stack = [];
                Popouts.setTrayDepth(0);
            }
            root.scheduleEmptyCheck();
        }

        function onCurrentNameChanged() {
            if (Popouts.currentName === "traymenu" && Popouts.trayItem)
                root.heldItem = Popouts.trayItem;
            // Closing clears currentName/trayItem; keep heldItem/stack so the
            // popout keeps its content until PopoutHost finishes fading out.
            if (Popouts.currentName === "traymenu")
                root.scheduleEmptyCheck();
        }
    }

    QsMenuOpener {
        id: opener
        menu: root.currentMenu
    }

    Connections {
        target: opener

        function onChildrenChanged() {
            if (Popouts.currentName === "traymenu")
                root.scheduleEmptyCheck();
        }
    }

    StyledRect {
        Layout.fillWidth: true
        visible: root.stack.length > 0
        Layout.preferredHeight: visible ? implicitHeight : 0
        implicitHeight: 36
        radius: 18
        color: Colors.secondary_container

        RowLayout {
            anchors.centerIn: parent
            spacing: 6

            MaterialIcon {
                icon: "chevron_left"
                size: 18
                color: Colors.on_secondary_container
            }

            Text {
                text: "Back"
                color: Colors.on_secondary_container
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
            }
        }

        DashState {
            anchors.fill: parent
            radius: 18
            color: Colors.on_secondary_container
            onClicked: root.popSubmenu()
        }
    }

    Repeater {
        model: opener.children

        delegate: Item {
            id: menuRow

            required property var modelData
            readonly property var entry: menuRow.modelData
            readonly property bool isSeparator: menuRow.entry ? menuRow.entry.isSeparator === true : false
            readonly property bool hasIcon: !!(menuRow.entry && menuRow.entry.icon && String(menuRow.entry.icon).length > 0)

            Layout.fillWidth: true
            implicitHeight: menuRow.isSeparator ? 1 : 36

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 1
                visible: menuRow.isSeparator
                color: Colors.outline_variant
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 8
                visible: !menuRow.isSeparator

                IconImage {
                    visible: menuRow.hasIcon
                    implicitSize: 18
                    asynchronous: true
                    source: menuRow.hasIcon ? menuRow.entry.icon : ""
                }

                Text {
                    Layout.fillWidth: true
                    text: menuRow.entry ? String(menuRow.entry.text || "").replace(/_(?!_)/g, "") : ""
                    elide: Text.ElideRight
                    color: menuRow.entry && menuRow.entry.enabled ? Colors.on_surface : Colors.outline
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.body
                }

                MaterialIcon {
                    visible: !!(menuRow.entry && menuRow.entry.hasChildren === true)
                    icon: "chevron_right"
                    size: 18
                    color: Colors.on_surface_variant
                }
            }

            DashState {
                visible: !menuRow.isSeparator
                anchors.fill: parent
                radius: 18
                color: Colors.on_surface
                disabled: !menuRow.entry || menuRow.entry.enabled === false
                onClicked: {
                    const entry = menuRow.entry;
                    if (!entry)
                        return;
                    if (entry.hasChildren) {
                        root.stack = root.stack.concat([entry]);
                        Popouts.setTrayDepth(root.stack.length);
                    } else {
                        entry.triggered();
                        Popouts.close();
                    }
                }
            }
        }
    }
}
