import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services
import "../../services/AssetPaths.js" as AssetPaths
import "../../services/DrawerRules.js" as DrawerRules
import "dashboard/common"
import "dashboard"

// Dashboard drawer content, visually matched to Caelestia's tabbed dashboard:
// a tab strip at the top and a swipeable pane area whose size follows the
// active tab (width and height animate when switching tabs). Service polling
// is gated on the drawer being open.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property bool active: false

    readonly property var allTabs: [
        { id: "dashboard", icon: "dashboard", label: "Dashboard", enabled: screenCfg.dashboard.showDashboard, component: mainTabComponent },
        { id: "media", icon: "queue_music", label: "Media", enabled: screenCfg.dashboard.showMedia, component: mediaTabComponent },
        { id: "performance", icon: "speed", label: "Performance", enabled: screenCfg.dashboard.showPerformance, component: performanceTabComponent },
        { id: "weather", icon: "cloud", label: "Weather", enabled: screenCfg.dashboard.showWeather, component: weatherTabComponent }
    ]
    readonly property var tabs: root.allTabs.filter(tab => tab.enabled)
    readonly property int tabCount: root.tabs.length
    readonly property int currentTab: {
        const index = root.tabs.findIndex(tab => tab.id === Drawers.dashboardTab);
        return index >= 0 ? index : 0;
    }
    readonly property string activeTabId: {
        const tab = root.tabs[Math.min(root.currentTab, root.tabCount - 1)];
        return tab ? tab.id : "";
    }
    readonly property string mediaGifPath: AssetPaths.resolvePath(screenCfg.paths.mediaGif, Quickshell.env("HOME"))
    readonly property bool mediaGifConfigured: root.active && root.activeTabId === "dashboard"
        && root.mediaGifPath !== "" && mediaGifFile.exists

    implicitWidth: root.tabCount > 0 ? view.implicitWidth + 32 : 360
    implicitHeight: root.tabCount > 0 ? 6 + tabsItem.implicitHeight + 16 + view.implicitHeight + 16 : 140

    Behavior on implicitWidth {
        Anim {
            type: Anim.DefaultSpatial
        }
    }
    Behavior on implicitHeight {
        Anim {
            type: Anim.DefaultSpatial
        }
    }

    function selectTab(index: int): void {
        if (root.tabCount === 0)
            return;
        const clamped = Math.max(0, Math.min(index, root.tabCount - 1));
        Drawers.setDashboardTab(root.tabs[clamped].id);
    }

    function showTab(tabId: string): void {
        for (let i = 0; i < root.tabs.length; i++) {
            if (root.tabs[i].id === tabId) {
                Drawers.setDashboardTab(tabId);
                return;
            }
        }
    }

    function showWeatherTab(): void {
        root.showTab("weather");
    }

    function showMediaTab(): void {
        root.showTab("media");
    }

    function syncBeatTracker(): void {
        BeatTracker.active = root.mediaGifConfigured;
    }

    function syncServices(): void {
        const on = root.active && root.tabCount > 0;
        SysMon.dashboardActive = on;
        Storage.dashboardActive = on;
        NetworkUsage.dashboardActive = on;
        SystemInfo.dashboardActive = on;
        Weather.dashboardActive = on;
        Lyrics.active = on && root.activeTabId === "media";
        root.syncBeatTracker();
        if (on && root.activeTabId === "weather")
            Weather.ensureFresh(false);
    }

    onActiveChanged: {
        root.syncServices();
        if (root.active && root.tabCount > 0)
            Weather.ensureFresh(false);
    }
    onMediaGifConfiguredChanged: root.syncBeatTracker()

    FileView {
        id: mediaGifFile
        path: root.active && root.activeTabId === "dashboard" ? root.mediaGifPath : ""
        blockLoading: false
        printErrors: false
        property bool exists: false
        onPathChanged: exists = false
        onLoaded: exists = true
        onLoadFailed: exists = false
    }
    onActiveTabIdChanged: root.syncServices()
    onTabsChanged: {
        if (root.tabCount > 0 && !root.tabs.some(tab => tab.id === Drawers.dashboardTab))
            Drawers.setDashboardTab(root.tabs[0].id);
        root.syncServices();
    }
    Component.onCompleted: root.syncServices()

    // Vertical drag-up on the open dashboard closes it without intercepting
    // child widget clicks (handler lives on the content ancestor, not an overlay).
    DragHandler {
        id: dashboardCloseDrag
        target: null
        xAxis.enabled: false
        enabled: root.active
        property bool fired: false
        onActiveChanged: { if (active) fired = false; }
        onTranslationChanged: {
            if (!active || fired)
                return;
            const threshold = Math.max(1, screenCfg.dashboard.dragThreshold || 50);
            if (DrawerRules.dashboardDrag(translation.y, threshold, true) === "close") { fired = true; Drawers.close(); }
        }
    }

    DashboardTabs {
        id: tabsItem
        x: 16
        y: 6
        width: parent.width - 32
        visible: root.tabCount > 0
        tabs: root.tabs
        currentIndex: root.currentTab
        onSelected: index => root.selectTab(index)
    }

    Item {
        id: emptyState
        visible: root.tabCount === 0
        anchors.fill: parent
        anchors.margins: 16

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 8

            DIcon {
                Layout.alignment: Qt.AlignHCenter
                icon: "dashboard_customize"
                size: 36
                color: Colors.on_surface_variant
            }

            DText {
                Layout.alignment: Qt.AlignHCenter
                text: "No dashboard tabs enabled"
                size: 16
                weight: Font.Medium
                color: Colors.on_surface
            }

            DText {
                Layout.alignment: Qt.AlignHCenter
                text: "Enable tabs in Settings → Dashboard"
                size: 12
                color: Colors.on_surface_variant
            }
        }
    }

    Item {
        id: viewWrapper
        visible: root.tabCount > 0
        x: 16
        y: tabsItem.y + tabsItem.implicitHeight + 16
        width: parent.width - 32
        height: view.implicitHeight
        clip: true

        Flickable {
            id: view

            readonly property int currentIndex: {
                const count = repeater.count;
                return count > 0 ? Math.min(root.currentTab, count - 1) : 0;
            }
            readonly property Item currentItem: {
                const count = repeater.count;
                return count > 0 ? repeater.itemAt(Math.min(root.currentTab, count - 1)) : null;
            }

            anchors.fill: parent
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds

            implicitWidth: currentItem?.implicitWidth ?? 0
            implicitHeight: currentItem?.implicitHeight ?? 0

            contentWidth: row.implicitWidth
            contentHeight: row.implicitHeight
            contentX: currentItem?.x ?? 0

            onContentXChanged: {
                if (!moving || !currentItem)
                    return;
                const offset = contentX - currentItem.x;
                if (offset > currentItem.implicitWidth / 2)
                    root.selectTab(root.currentTab + 1);
                else if (offset < -currentItem.implicitWidth / 2)
                    root.selectTab(root.currentTab - 1);
            }

            onDragEnded: {
                if (!currentItem)
                    return;
                const offset = contentX - currentItem.x;
                if (offset > currentItem.implicitWidth / 10)
                    root.selectTab(root.currentTab + 1);
                else if (offset < -currentItem.implicitWidth / 10)
                    root.selectTab(root.currentTab - 1);
                contentX = Qt.binding(() => currentItem?.x ?? 0);
            }

            Behavior on contentX {
                Anim {
                    type: Anim.DefaultSpatial
                }
            }

            RowLayout {
                id: row
                spacing: 0

                Repeater {
                    id: repeater
                    model: root.tabs

                    delegate: Loader {
                        id: paneLoader

                        required property int index
                        required property var modelData

                        Layout.alignment: Qt.AlignTop
                        sourceComponent: modelData.component

                        onLoaded: {
                            if (item.paneActive !== undefined)
                                item.paneActive = Qt.binding(() => root.active && paneLoader.index === view.currentIndex);
                            if (item.weatherClicked)
                                item.weatherClicked.connect(root.showWeatherTab);
                            if (item.mediaClicked)
                                item.mediaClicked.connect(root.showMediaTab);
                        }
                    }
                }
            }
        }
    }

    Component {
        id: mainTabComponent
        MainTab {}
    }

    Component {
        id: mediaTabComponent
        MediaTab {}
    }

    Component {
        id: performanceTabComponent
        PerformanceTab {}
    }

    Component {
        id: weatherTabComponent
        WeatherTab {}
    }
}
