pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "../../../services/LauncherSearch.js" as Search

// Calculator result row: result/error/placeholder, click to copy, and an
// expanding "Open in calculator" pill.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    readonly property var screenTokens: Appearance.forScreen(windowScreenName)
    property var rowData: ({})
    property bool selected: false
    property string openLabel: "Open in calculator"

    signal hovered()
    signal copyRequested()

    readonly property bool empty: !!rowData.calcEmpty
    readonly property bool calcError: !!rowData.calcError
    readonly property string display: String(rowData.name === undefined || rowData.name === null ? "" : rowData.name)
    readonly property string expression: String(rowData.expression === undefined || rowData.expression === null ? "" : rowData.expression)
    readonly property bool hasExpression: expression.trim() !== ""
    readonly property bool showPill: hasExpression && !empty
    readonly property bool pillHovered: pillTouch.containsMouse

    function openInCalculator(): void {
        if (!hasExpression)
            return;
        const terminal = Array.from(screenCfg.general.apps.terminal ?? ["foot"]).map(value => String(value));
        const script = "exec qalc -i " + Search.shellQuote(expression);
        Quickshell.execDetached(terminal.concat(["-e", "fish", "-C", script]));
        Drawers.close();
    }

    StyledRect {
        anchors.fill: parent
        radius: screenTokens.radii.card
        color: Colors.secondary_container
        opacity: root.selected ? 1 : 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    StyledRect {
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        height: 44
        radius: 22
        color: root.selected ? Colors.surface_container_highest : Colors.surface_container_high

        MaterialIcon {
            anchors.centerIn: parent
            icon: "function"
            size: 24
            color: root.selected ? Colors.on_secondary_container : Colors.on_surface
        }
    }

    Text {
        x: 68
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 68 - (pill.visible ? pill.width + 28 : 20)
        text: root.display
        color: root.empty
            ? Colors.on_surface_variant
            : (root.calcError ? Colors.error : Colors.on_surface)
        font.family: screenTokens.fonts.ui
        font.pixelSize: 16
        font.weight: Font.Medium
        elide: Text.ElideLeft
        maximumLineCount: 1

        Behavior on color {
            CAnim {}
        }
    }

    StyledRect {
        id: pill
        visible: root.showPill
        z: 120
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        height: 36
        width: implicitWidth
        implicitWidth: (root.pillHovered ? openLabelText.implicitWidth + 8 : 0) + 46
        radius: height / 2
        color: Colors.tertiary
        clip: true

        Behavior on implicitWidth {
            Anim {
                type: Anim.Emphasized
            }
        }

        Text {
            id: openLabelText
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: openIcon.left
            anchors.rightMargin: 6
            text: root.openLabel
            color: Colors.on_tertiary
            opacity: root.pillHovered ? 1 : 0
            font.family: screenTokens.fonts.ui
            font.pixelSize: 13
            font.weight: Font.Medium

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        MaterialIcon {
            id: openIcon
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: 11
            icon: "open_in_new"
            size: 20
            color: Colors.on_tertiary
        }

        DashState {
            id: pillTouch
            anchors.fill: parent
            radius: 18
            color: Colors.on_tertiary
            onClicked: root.openInCalculator()
            onEntered: root.hovered()
        }
    }

    StateLayer {
        radius: screenTokens.radii.card
        hovered: rowMouse.containsMouse
        pressed: rowMouse.pressed
    }

    MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hovered()
        onClicked: root.copyRequested()
    }
}
