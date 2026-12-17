import QtQuick
import qs.components
import qs.services
import "SettingsPages.js" as PageCatalog

// Right settings panel content: page header with scope controls, monitor
// override error banner and scrollable page loader with switch animation.
Item {
    id: root

    property var currentPage: null
    property string pageShown: Settings.page
    property int lastPageIndex: Math.max(0, pageIndex(Settings.page))

    signal closeRequested
    signal focusRequested

    readonly property bool pagePerScreen: !!root.currentPage && root.currentPage.perScreen === true
    readonly property bool pageCanReset: !root.currentPage || root.currentPage.resettable !== false

    function pageIndex(id: string): int {
        const pages = PageCatalog.pages;
        for (let i = 0; i < pages.length; i++) {
            if (pages[i].id === id)
                return i;
        }
        return 0;
    }

    Connections {
        target: Settings
        function onPageChanged() {
            pageFlick.contentY = 0;
            pageSwitchAnim.restart();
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
        title: root.currentPage ? root.currentPage.title : ""
        subtitle: root.currentPage ? root.currentPage.subtitle : ""
        canReset: root.pageCanReset
        showScopeSelector: root.pagePerScreen
        scopeShowReset: root.pagePerScreen
        onResetRequested: {
            if (SettingsScope.isScreen)
                return;
            root.focusRequested();
            const page = pageLoader.item;
            if (page && typeof page.resetPage === "function")
                page.resetPage();
        }
        onResetMonitorRequested: {
            root.focusRequested();
            SettingsScope.resetMonitor();
        }
        onCloseRequested: root.closeRequested()
    }

    ScopeErrorBanner {
        id: scopeBanner
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.leftMargin: 28
        anchors.rightMargin: 24
        anchors.topMargin: 12
        visible: root.pagePerScreen && SettingsScope.isScreen && SettingsScope.error.length > 0
        height: visible ? implicitHeight : 0
    }

    Flickable {
        id: pageFlick
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: scopeBanner.visible ? scopeBanner.bottom : header.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: 28
        anchors.rightMargin: 20
        anchors.topMargin: 18
        anchors.bottomMargin: 20
        contentWidth: width
        contentHeight: pageLoader.item ? pageLoader.item.implicitHeight + 12 : 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        enabled: !(SettingsScope.readOnly && root.pagePerScreen)

        SettingsPageLoader {
            id: pageLoader
            width: pageFlick.width - 12
            enabled: !(SettingsScope.readOnly && root.pagePerScreen)
            pageShown: root.pageShown
            currentPage: root.currentPage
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
                    const nextIndex = root.pageIndex(Settings.page);
                    const offset = 28 * (nextIndex > root.lastPageIndex ? 1 : -1);
                    root.lastPageIndex = nextIndex;
                    root.pageShown = Settings.page;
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
