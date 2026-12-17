import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Compact pill that switches the settings window between Global and a
// monitor's sparse config/tokens overrides. The menu is drawn in the window
// overlay so scroll containers never clip it.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property bool open: false
    signal resetMonitorRequested

    readonly property string currentLabel: SettingsScope.isScreen ? SettingsScope.screen : "Global"
    readonly property string scopeIcon: SettingsScope.isScreen ? "monitor" : "public"
    readonly property var menuModel: {
        const items = [{ name: "", label: "Global" }];
        for (const name of SettingsScope.screens)
            items.push({ name: String(name), label: String(name) });
        return items;
    }

    implicitWidth: Math.max(132, pillRow.implicitWidth + 30)
    implicitHeight: 40

    function pick(name): void {
        root.open = false;
        SettingsScope.select(String(name || ""));
    }

    function resetMonitor(): void {
        root.open = false;
        root.resetMonitorRequested();
        SettingsScope.resetMonitor();
    }

    function syncMenuPosition(): void {
        if (root.open)
            menu.at = root.mapToItem(overlay, 0, 0);
    }

    onOpenChanged: {
        if (root.open)
            Qt.callLater(() => root.syncMenuPosition());
    }

    StyledRect {
        id: pill
        anchors.fill: parent
        radius: height / 2
        color: Colors.surface_container_high
        border.width: root.open ? 1 : 0
        border.color: Colors.primary

        Behavior on border.width {
            Anim { type: Anim.DefaultEffects }
        }

        RowLayout {
            id: pillRow
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 10
            spacing: 6

            MaterialIcon {
                icon: root.scopeIcon
                size: 18
                color: Colors.on_surface_variant
            }

            Text {
                Layout.fillWidth: true
                text: root.currentLabel
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.secondary
                font.weight: screenTokens.fonts.weightMedium
                elide: Text.ElideRight
            }

            MaterialIcon {
                icon: root.open ? "expand_less" : "expand_more"
                size: 18
                color: Colors.on_surface_variant
            }
        }

        StateLayer {
            radius: pill.radius
            hovered: pillMouse.containsMouse
            pressed: pillMouse.pressed
        }

        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.open = !root.open
        }
    }

    Item {
        id: overlay
        parent: root.Window.contentItem
        anchors.fill: parent
        z: 1000
        visible: root.open || menu.opacity > 0.001

        Connections {
            target: overlay
            function onWidthChanged() { root.syncMenuPosition(); }
            function onHeightChanged() { root.syncMenuPosition(); }
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.open
            acceptedButtons: Qt.AllButtons
            onPressed: root.open = false
            onWheel: root.open = false
        }

        StyledRect {
            id: menu
            property point at: Qt.point(0, 0)
            readonly property real naturalHeight: menuColumn.implicitHeight + 12
            readonly property real spaceBelow: overlay.height - (at.y + root.height + 6) - 8
            readonly property real spaceAbove: at.y - 6 - 8
            readonly property bool above: naturalHeight > spaceBelow && spaceAbove > spaceBelow

            x: Math.max(8, Math.min(at.x + root.width - width, overlay.width - width - 8))
            y: above ? at.y - height - 6 : at.y + root.height + 6
            width: Math.max(root.width, 232)
            height: naturalHeight
            radius: 16
            color: Colors.surface_container
            border.width: 1
            border.color: Colors.outline_variant
            opacity: root.open ? 1 : 0
            scale: root.open ? 1 : 0.9
            transformOrigin: above ? Item.Bottom : Item.Top

            Behavior on opacity {
                Anim { type: Anim.DefaultEffects }
            }
            Behavior on scale {
                Anim { type: Anim.DefaultSpatial }
            }

            Column {
                id: menuColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 6
                spacing: 2

                Repeater {
                    model: root.menuModel
                    delegate: Item {
                        id: scopeRow
                        required property var modelData
                        readonly property bool chosen: String(modelData.name) === String(SettingsScope.screen)
                        width: menuColumn.width
                        height: 40

                        StyledRect {
                            anchors.fill: parent
                            radius: 12
                            color: scopeRow.chosen
                                ? Colors.secondary_container
                                : scopeMouse.containsMouse ? Colors.surface_container_high : "transparent"

                            Behavior on color {
                                CAnim {}
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 10
                            spacing: 8

                            Text {
                                Layout.fillWidth: true
                                text: scopeRow.modelData.label
                                color: scopeRow.chosen ? Colors.on_secondary_container : Colors.on_surface
                                font.family: screenTokens.fonts.ui
                                font.pixelSize: screenTokens.fonts.secondary
                                font.weight: scopeRow.chosen ? screenTokens.fonts.weightMedium : screenTokens.fonts.weightRegular
                                elide: Text.ElideRight
                            }

                            MaterialIcon {
                                visible: scopeRow.chosen
                                icon: "check"
                                size: 18
                                color: Colors.primary
                            }
                        }

                        StateLayer {
                            radius: 12
                            hovered: scopeMouse.containsMouse
                            pressed: scopeMouse.pressed
                        }

                        MouseArea {
                            id: scopeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.pick(scopeRow.modelData.name)
                        }
                    }
                }

                Rectangle {
                    visible: SettingsScope.isScreen
                    width: menuColumn.width
                    height: visible ? 1 : 0
                    color: Colors.outline_variant
                }

                Item {
                    id: resetRow
                    visible: SettingsScope.isScreen
                    width: menuColumn.width
                    height: visible ? 42 : 0

                    StyledRect {
                        anchors.fill: parent
                        radius: 12
                        color: resetMouse.containsMouse ? Colors.surface_container_high : "transparent"

                        Behavior on color {
                            CAnim {}
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 8

                        MaterialIcon {
                            icon: "restart_alt"
                            size: 18
                            color: Colors.error
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Reset monitor overrides"
                            color: Colors.error
                            font.family: screenTokens.fonts.ui
                            font.pixelSize: screenTokens.fonts.secondary
                            elide: Text.ElideRight
                        }
                    }

                    StateLayer {
                        radius: 12
                        tint: Colors.error
                        hovered: resetMouse.containsMouse
                        pressed: resetMouse.pressed
                    }

                    MouseArea {
                        id: resetMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.resetMonitor()
                    }
                }
            }
        }
    }
}
