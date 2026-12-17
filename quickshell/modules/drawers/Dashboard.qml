import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "dashboard"

// Dashboard drawer content: tab host (Dashboard, Media, Performance, Weather)
// with horizontal swipe/click switching, per-tab height animation and service
// polling gated on the drawer being open. The selected tab lives in
// Drawers.dashboardTab so it persists while the drawer is closed and can be
// changed through `qs ipc call dashboard tab <id>`.
Item {
    id: root

    property bool active: false

    readonly property real paneWidth: 824
    readonly property var allTabs: [
        { id: "dashboard", icon: "dashboard", label: "Dashboard", enabled: Config.dashboard.showDashboard, component: mainTabComponent },
        { id: "media", icon: "queue_music", label: "Media", enabled: Config.dashboard.showMedia, component: mediaTabComponent },
        { id: "performance", icon: "speed", label: "Performance", enabled: Config.dashboard.showPerformance, component: performanceTabComponent },
        { id: "weather", icon: "cloud", label: "Weather", enabled: Config.dashboard.showWeather, component: weatherTabComponent }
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

    implicitWidth: root.paneWidth + 32
    implicitHeight: root.tabCount > 0
        ? tabsItem.y + tabsItem.implicitHeight + 10 + view.implicitHeight + 12
        : 132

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

    // Load a pane when it is current or when a swipe brings it into view.
    // Uses the fixed pane width instead of Loader.implicitWidth to avoid a
    // binding loop between `active` and the loaded item's implicit size.
    function paneNear(index: int): bool {
        const vx = view.visibleArea.xPosition * view.contentWidth;
        const vex = vx + view.visibleArea.widthRatio * view.contentWidth;
        const left = index * root.paneWidth;
        const right = left + root.paneWidth;
        return (vx >= left && vx <= right) || (vex >= left && vex <= right);
    }

    function syncServices(): void {
        const on = root.active && root.tabCount > 0;
        SysMon.dashboardActive = on;
        Storage.dashboardActive = on;
        NetworkUsage.dashboardActive = on;
        SystemInfo.dashboardActive = on;
        Weather.dashboardActive = on;
        Lyrics.active = on && root.activeTabId === "media";
        if (on && root.activeTabId === "weather")
            Weather.ensureFresh(false);
    }

    onActiveChanged: {
        root.syncServices();
        if (root.active && root.tabCount > 0)
            Weather.ensureFresh(false);
    }
    onActiveTabIdChanged: root.syncServices()
    onTabsChanged: {
        if (root.tabCount > 0 && !root.tabs.some(tab => tab.id === Drawers.dashboardTab))
            Drawers.setDashboardTab(root.tabs[0].id);
        root.syncServices();
    }
    Component.onCompleted: root.syncServices()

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

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                icon: "dashboard_customize"
                size: 40
                color: Colors.on_surface_variant
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "No dashboard tabs enabled"
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: 16
                font.weight: Appearance.fonts.weightMedium
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Enable tabs in Settings → Dashboard"
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.secondary
            }
        }
    }

    Item {
        id: viewWrapper
        visible: root.tabCount > 0
        x: 16
        y: tabsItem.y + tabsItem.implicitHeight + 10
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

            implicitWidth: root.paneWidth
            implicitHeight: currentItem?.implicitHeight ?? 0

            contentWidth: row.width
            contentHeight: row.height
            contentX: currentItem?.x ?? 0

            onContentXChanged: {
                if (!moving || !currentItem)
                    return;
                const offset = contentX - currentItem.x;
                if (offset > root.paneWidth / 2)
                    root.selectTab(root.currentTab + 1);
                else if (offset < -root.paneWidth / 2)
                    root.selectTab(root.currentTab - 1);
            }

            onDragEnded: {
                if (!currentItem)
                    return;
                const offset = contentX - currentItem.x;
                if (offset > root.paneWidth / 10)
                    root.selectTab(root.currentTab + 1);
                else if (offset < -root.paneWidth / 10)
                    root.selectTab(root.currentTab - 1);
                contentX = Qt.binding(() => currentItem?.x ?? 0);
            }

            Behavior on contentX {
                NumberAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }

            Row {
                id: row
                spacing: 0

                Repeater {
                    id: repeater
                    model: root.tabs

                    delegate: Loader {
                        id: paneLoader

                        required property int index
                        required property var modelData

                        width: root.paneWidth
                        sourceComponent: modelData.component
                        active: index === view.currentIndex || root.paneNear(index)

                        onLoaded: {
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
