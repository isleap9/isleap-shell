import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import qs.modules.settings.pages
import "SettingsPages.js" as PageCatalog

// Floating settings window: left navigation with cross-page search, right
// panel on surface_container with the selected page and per-page reset.
FloatingWindow {
    id: win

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
        function onPageChanged() {
            pageFlick.contentY = 0;
        }
    }

    // Rounded window surface.
    Rectangle {
        anchors.fill: parent
        radius: Appearance.radii.cardLarge
        color: Colors.surface
        antialiasing: true

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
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
            radius: Appearance.radii.card
            color: Colors.surface_container
            clip: true

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }

            SettingsHeader {
                id: header
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 28
                anchors.rightMargin: 24
                anchors.topMargin: 24
                title: win.currentPage ? win.currentPage.title : ""
                subtitle: win.currentPage ? win.currentPage.subtitle : ""
                canReset: !win.currentPage || win.currentPage.resettable !== false
                onResetRequested: {
                    rootItem.forceActiveFocus();
                    const page = pageLoader.item;
                    if (page && typeof page.resetPage === "function")
                        page.resetPage();
                }
                onCloseRequested: Settings.hide()
            }

            Flickable {
                id: pageFlick
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: header.bottom
                anchors.bottom: parent.bottom
                anchors.leftMargin: 28
                anchors.rightMargin: 20
                anchors.topMargin: 18
                anchors.bottomMargin: 20
                contentWidth: width
                contentHeight: pageLoader.item ? pageLoader.item.implicitHeight + 12 : 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Loader {
                    id: pageLoader
                    width: pageFlick.width - 12
                    sourceComponent: {
                        switch (Settings.page) {
                        case "appearance":
                            return appearanceComp;
                        case "bar":
                            return barComp;
                        case "monitors":
                            return monitorsComp;
                        case "drawers":
                            return drawersComp;
                        case "dashboard":
                            return dashboardComp;
                        case "launcher":
                            return launcherComp;
                        case "files":
                            return filesComp;
                        case "notifications":
                            return notificationsComp;
                        case "wallpaper":
                            return wallpaperComp;
                        case "animations":
                            return animationsComp;
                        case "keybinds":
                            return keybindsComp;
                        case "services":
                            return servicesComp;
                        case "about":
                            return aboutComp;
                        default:
                            return placeholderComp;
                        }
                    }
                    onLoaded: item.width = Qt.binding(() => pageLoader.width)
                }
            }

            Rectangle {
                visible: pageFlick.contentHeight > pageFlick.height
                width: 4
                radius: 2
                color: Colors.outline_variant
                x: panel.width - 12
                y: pageFlick.y + (pageFlick.contentY / Math.max(1, pageFlick.contentHeight)) * pageFlick.height
                height: Math.max(28, (pageFlick.height / Math.max(1, pageFlick.contentHeight)) * pageFlick.height)
            }
        }
    }

    Component { id: appearanceComp; AppearancePage {} }
    Component { id: barComp; BarPage {} }
    Component { id: monitorsComp; MonitorsPage {} }
    Component { id: drawersComp; DrawersPage {} }
    Component { id: dashboardComp; DashboardPage {} }
    Component { id: launcherComp; LauncherPage {} }
    Component { id: filesComp; FileManagerPage {} }
    Component { id: notificationsComp; NotificationsPage {} }
    Component { id: wallpaperComp; WallpaperPage {} }
    Component { id: animationsComp; AnimationsPage {} }
    Component { id: keybindsComp; KeybindsPage {} }
    Component { id: servicesComp; ServicesPage {} }
    Component { id: aboutComp; AboutPage {} }
    Component {
        id: placeholderComp
        PlaceholderPage {
            pageTitle: win.currentPage ? win.currentPage.title : ""
            pageIcon: win.currentPage ? win.currentPage.icon : "construction"
        }
    }
}
