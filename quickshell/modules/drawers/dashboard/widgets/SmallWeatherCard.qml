import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Compact weather card on the main dashboard tab: condition icon, big
// temperature and condition text. Clicking jumps to the Weather tab.
StyledRect {
    id: root

    radius: Appearance.radii.cardLarge
    color: Colors.surface_container

    readonly property bool hasData: Weather.enabled && Weather.current !== null

    signal clicked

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
            const city = String(Config.dashboard.weather.city || "").trim();
            return city.length > 0 ? "Resolving " + city + "…" : "Set a city in Settings → Dashboard";
        }
        if (Weather.loading)
            return "Loading forecast…";
        if (Weather.error.length > 0)
            return Weather.error;
        return "No forecast yet";
    }

    Item {
        anchors.fill: parent
        anchors.margins: 16

        RowLayout {
            anchors.fill: parent
            visible: root.hasData
            spacing: 10

            MaterialIcon {
                icon: Weather.current ? Weather.current.icon : "cloud"
                size: 52
                color: Colors.secondary
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    text: Weather.current ? root.tempText(Weather.current.temp) : "--°"
                    color: Colors.primary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 38
                    font.weight: Appearance.fonts.weightLight
                    lineHeight: 0.95
                }

                Text {
                    Layout.fillWidth: true
                    text: Weather.current ? Weather.current.text : ""
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                    font.weight: Appearance.fonts.weightMedium
                    elide: Text.ElideRight
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            visible: !root.hasData
            spacing: 10

            MaterialIcon {
                icon: Weather.enabled && Weather.hasLocation ? "cloud_off" : "location_off"
                size: 36
                color: Colors.on_surface_variant
            }

            Text {
                Layout.fillWidth: true
                text: root.message()
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.caption
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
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
