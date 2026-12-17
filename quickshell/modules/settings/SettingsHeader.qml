import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Right panel header: page title/subtitle, scope selector and reset actions,
// and the close button.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property string title: ""
    property string subtitle: ""
    property bool canReset: true
    // Scope controls are only shown on pages that edit per-screen keys.
    property bool showScopeSelector: false
    property bool scopeShowReset: true

    signal resetRequested
    signal resetMonitorRequested
    signal closeRequested

    implicitHeight: 64

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: actions.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Text {
            Layout.fillWidth: true
            text: root.title
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.pageTitle
            font.weight: screenTokens.fonts.weightMedium
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            text: root.subtitle
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
            elide: Text.ElideRight
        }
    }

    RowLayout {
        id: actions
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        ScopeSelector {
            id: scopeSelector
            visible: root.showScopeSelector
            Layout.alignment: Qt.AlignVCenter
            onVisibleChanged: if (!scopeSelector.visible) scopeSelector.open = false
        }

        // ScopeSelector's menu item applies the monitor reset itself (and emits
        // its own signal), so it is deliberately not wired to root here.
        PillButton {
            visible: root.showScopeSelector && root.scopeShowReset && SettingsScope.isScreen
            text: "Reset monitor"
            icon: "restart_alt"
            Layout.alignment: Qt.AlignVCenter
            onClicked: root.resetMonitorRequested()
        }

        PillButton {
            visible: root.canReset && !SettingsScope.isScreen
            text: "Reset page"
            icon: "restart_alt"
            Layout.alignment: Qt.AlignVCenter
            onClicked: root.resetRequested()
        }

        IconButton {
            diameter: 40
            iconSize: 20
            icon: "close"
            background: Colors.surface_container_high
            foreground: Colors.on_surface_variant
            onClicked: root.closeRequested()
        }
    }
}
