import QtQuick
import qs.modules.settings.pages

// Maps the page id currently shown to its settings page component. Unknown
// ids fall back to PlaceholderPage so IPC/CLI showPage stays safe.
Loader {
    id: root

    property string pageShown: ""
    property var currentPage: null

    sourceComponent: {
        switch (root.pageShown) {
        case "appearance":
            return appearanceComp;
        case "bar":
            return barComp;
        case "monitors":
            return monitorsComp;
        case "drawers":
            return drawersComp;
        case "sidebar":
            return sidebarComp;
        case "utilities":
            return utilitiesComp;
        case "osd":
            return osdComp;
        case "dashboard":
            return dashboardComp;
        case "launcher":
            return launcherComp;
        case "files":
            return filesComp;
        case "notifications":
            return notificationsComp;
        case "session":
            return sessionComp;
        case "apps":
            return appsComp;
        case "power":
            return powerComp;
        case "language":
            return languageComp;
        case "wallpaper":
            return wallpaperComp;
        case "background":
            return backgroundComp;
        case "animations":
            return animationsComp;
        case "tokens":
            return tokensComp;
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

    onLoaded: item.width = Qt.binding(() => root.width)

    Component { id: appearanceComp; AppearancePage {} }
    Component { id: barComp; BarPage {} }
    Component { id: monitorsComp; MonitorsPage {} }
    Component { id: drawersComp; DrawersPage {} }
    Component { id: sidebarComp; SidebarPage {} }
    Component { id: utilitiesComp; UtilitiesPage {} }
    Component { id: osdComp; OsdPage {} }
    Component { id: dashboardComp; DashboardPage {} }
    Component { id: launcherComp; LauncherPage {} }
    Component { id: filesComp; FileManagerPage {} }
    Component { id: notificationsComp; NotificationsPage {} }
    Component { id: sessionComp; SessionPage {} }
    Component { id: appsComp; AppsPage {} }
    Component { id: powerComp; PowerPage {} }
    Component { id: languageComp; LanguageRegionPage {} }
    Component { id: wallpaperComp; WallpaperPage {} }
    Component { id: backgroundComp; BackgroundPage {} }
    Component { id: animationsComp; AnimationsPage {} }
    Component { id: tokensComp; TokensPage {} }
    Component { id: keybindsComp; KeybindsPage {} }
    Component { id: cliComp; CliPage {} }
    Component { id: servicesComp; ServicesPage {} }
    Component { id: aboutComp; AboutPage {} }
    Component {
        id: placeholderComp
        PlaceholderPage {
            pageTitle: root.currentPage ? root.currentPage.title : ""
            pageIcon: root.currentPage ? root.currentPage.icon : "construction"
        }
    }
}
