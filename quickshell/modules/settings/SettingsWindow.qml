import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "SettingsPages.js" as PageCatalog

// Floating settings window: left navigation with cross-page search and the
// right panel on surface_container hosting the scoped settings content.
FloatingWindow {
    id: win
    readonly property var screenTokens: Appearance.forScreen(win.screen && win.screen.name ? win.screen.name : "")

    visible: Settings.opened
    title: "Quickshell Settings"
    color: "transparent"
    implicitWidth: 1100
    implicitHeight: 760
    minimumSize: Qt.size(900, 620)

    onClosed: {
        if (Settings.opened)
            Settings.hide();
    }

    readonly property var pages: PageCatalog.pages

    readonly property var currentPage: {
        for (let i = 0; i < pages.length; i++) {
            if (pages[i].id === Settings.page)
                return pages[i];
        }
        return pages[0];
    }

    Connections {
        target: Settings
        function onOpenedChanged() {
            if (Settings.opened)
                rootItem.forceActiveFocus();
        }
    }

    // Rounded window surface; matches Hyprland's window border rounding.
    Rectangle {
        anchors.fill: parent
        radius: Hypr.windowRounding
        color: Colors.surface
        antialiasing: true

        Behavior on color {
            CAnim {}
        }
    }

    Item {
        id: rootItem
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: event => {
            if (nav.query.length > 0)
                nav.clearQuery();
            else
                Settings.hide();
            event.accepted = true;
        }

        SettingsNav {
            id: nav
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.leftMargin: 24
            anchors.topMargin: 24
            anchors.bottomMargin: 20
            width: 220
            pages: win.pages
            selectedId: Settings.page

            onPageSelected: pageId => {
                Settings.page = pageId;
                rootItem.forceActiveFocus();
            }
            onResultSelected: pageId => {
                nav.clearQuery();
                Settings.page = pageId;
                rootItem.forceActiveFocus();
            }
            onEscapePressed: Settings.hide()
        }

        // Right panel on surface_container.
        StyledRect {
            id: panel
            x: 264
            y: 12
            width: parent.width - 264 - 12
            height: parent.height - 24
            radius: screenTokens.radii.card
            color: Colors.surface_container
            clip: true

            Behavior on color {
                CAnim {}
            }

            SettingsContent {
                id: content
                anchors.fill: parent
                currentPage: win.currentPage
                onCloseRequested: Settings.hide()
                onFocusRequested: rootItem.forceActiveFocus()
            }
        }
    }
}
