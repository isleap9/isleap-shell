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
    property string pageShown: Settings.page
    property int lastPageIndex: Math.max(0, pageIndex(Settings.page))

    function pageIndex(id: string): int {
        for (let i = 0; i < pages.length; i++) {
            if (pages[i].id === id)
                return i;
        }
        return 0;
    }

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
            pageSwitchAnim.restart();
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
                        switch (win.pageShown) {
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
                        case "cli":
                            return cliComp;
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

                SequentialAnimation {
                    id: pageSwitchAnim
                    running: false

                    Anim {
                        target: pageLoader
                        property: "opacity"
                        to: 0
                        type: Anim.DefaultEffects
                    }
                    ScriptAction {
                        script: {
                            const nextIndex = win.pageIndex(Settings.page);
                            const offset = 28 * (nextIndex > win.lastPageIndex ? 1 : -1);
                            win.lastPageIndex = nextIndex;
                            win.pageShown = Settings.page;
                            pageLoader.y = offset;
                            pageLoader.opacity = 0;
                        }
                    }
                    ParallelAnimation {
                        Anim {
                            target: pageLoader
                            property: "opacity"
                            to: 1
                            type: Anim.SlowEffects
                        }
                        Anim {
                            target: pageLoader
                            property: "y"
                            to: 0
                            type: Anim.SlowEffects
                        }
                    }
                }
            }

            ScrollBar {
                id: pageScroll
                anchors.right: parent.right
                anchors.rightMargin: 6
                y: pageFlick.y
                width: 14
                height: pageFlick.height
                flickable: pageFlick
                z: 10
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
    Component { id: cliComp; CliPage {} }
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
