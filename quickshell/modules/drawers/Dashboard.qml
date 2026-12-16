import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// Dashboard drawer content: weather card on the left, system resource rings
// and 60-second CPU/GPU sparkline on the right.
Item {
    id: root

    property bool active: false

    implicitWidth: 856
    implicitHeight: 316

    onActiveChanged: {
        SysMon.dashboardActive = root.active;
        Weather.dashboardActive = root.active;
        if (root.active)
            Weather.ensureFresh(false);
    }

    Component.onCompleted: {
        SysMon.dashboardActive = root.active;
        Weather.dashboardActive = root.active;
        if (root.active)
            Weather.ensureFresh(false);
    }

    Component.onDestruction: {
        if (root.active) {
            SysMon.dashboardActive = false;
            Weather.dashboardActive = false;
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 12

        DashboardWeatherCard {
            Layout.preferredWidth: 336
            Layout.fillHeight: true
        }

        DashboardResourcesCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
