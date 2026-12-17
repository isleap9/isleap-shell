import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "../common"

// Compact weather card on the main dashboard tab: 57.6pt condition icon,
// headline temperature and up to two lines of condition text, on a 42px
// rounded surfaceContainer card.
StyledRect {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property bool paneActive: true

    readonly property bool hasData: Weather.enabled && Weather.current !== null

    signal clicked

    radius: 42
    color: Colors.surface_container
    implicitHeight: contentItem.implicitHeight + 40

    function tempText(value): string {
        if (value === null || value === undefined || !isFinite(Number(value)))
            return "--°";
        return Math.round(Number(value)) + "°";
    }

    function message(): string {
        if (!Weather.enabled)
            return "Weather is disabled";
        if (!Weather.hasLocation) {
            if (Weather.geocoding)
                return "Looking up location…";
            const city = String(screenCfg.dashboard.weather.city || "").trim();
            return city.length > 0 ? "Resolving " + city + "…" : "Set a city in Settings → Dashboard";
        }
        if (Weather.loading)
            return "Loading forecast…";
        if (Weather.error.length > 0)
            return Weather.error;
        return "No forecast yet";
    }

    Item {
        id: contentItem

        anchors.centerIn: parent
        implicitWidth: iconItem.implicitWidth + info.implicitWidth + info.anchors.leftMargin
        implicitHeight: Math.max(iconItem.implicitHeight, info.implicitHeight)

        DIcon {
            id: iconItem

            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            visible: root.hasData
            icon: Weather.current ? Weather.current.icon : "cloud"
            size: 36 * 1.6
            color: Colors.secondary
        }

        DIcon {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            visible: !root.hasData
            icon: Weather.enabled && Weather.hasLocation ? "cloud_off" : "location_off"
            size: 36
            color: Colors.on_surface_variant
        }

        Column {
            id: info

            anchors.verticalCenter: parent.verticalCenter
            anchors.left: root.hasData ? iconItem.right : parent.left
            anchors.leftMargin: root.hasData ? 20 : 12
            spacing: 4

            DText {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.hasData
                animate: true
                text: root.hasData ? root.tempText(Weather.current.temp) : "--°"
                color: Colors.primary
                size: 28
                weight: Font.DemiBold
                horizontalAlignment: Text.AlignHCenter
            }

            DText {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.hasData
                animate: true
                text: Weather.current ? Weather.current.text : ""
                size: 12
                color: Colors.on_surface
                elide: Text.ElideRight
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                horizontalAlignment: Text.AlignHCenter
                width: Math.min(implicitWidth, 275 - iconItem.implicitWidth - 20 - 32)
            }

            DText {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !root.hasData
                text: root.message()
                size: 12
                color: Colors.on_surface_variant
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                width: Math.min(implicitWidth, 275 - 36 - 12 - 52)
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
