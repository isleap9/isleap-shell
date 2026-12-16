import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Weather half of the dashboard: current conditions and 5-day forecast.
StyledRect {
    id: root

    radius: Appearance.radii.card
    color: Colors.surface_container

    function tempText(value): string {
        if (value === null || value === undefined || !isFinite(Number(value)))
            return "--°";
        return Math.round(Number(value)) + "°";
    }

    function tempWithUnit(value): string {
        if (value === null || value === undefined || !isFinite(Number(value)))
            return "--";
        return Math.round(Number(value)) + Weather.tempUnit;
    }

    function feelsLikeText(): string {
        if (!Weather.current)
            return "";
        return "Feels like " + root.tempWithUnit(Weather.current.feelsLike);
    }

    function highLowText(): string {
        if (!Weather.daily || Weather.daily.length === 0)
            return "";
        const today = Weather.daily[0];
        return "H " + root.tempText(today.high) + "   L " + root.tempText(today.low);
    }

    function weatherMessage(): string {
        if (!Weather.enabled)
            return "Weather is disabled\nEnable it in Settings → Dashboard";
        if (!Weather.hasLocation) {
            if (Weather.geocoding)
                return "Looking up location…";
            const city = String(Config.dashboard.weather.city || "").trim();
            if (city.length > 0)
                return "Resolving " + city + "…";
            return "Set a city in\nSettings → Dashboard";
        }
        if (Weather.loading)
            return "Loading forecast…";
        if (Weather.error.length > 0)
            return Weather.error;
        return "No forecast yet";
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            MaterialIcon {
                icon: Weather.enabled ? "location_on" : "location_off"
                size: 20
                color: Colors.primary
            }

            Text {
                Layout.fillWidth: true
                text: Weather.enabled ? Weather.cityLabel : "Weather"
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: 16
                font.weight: Appearance.fonts.weightMedium
                elide: Text.ElideRight
            }

            Text {
                visible: Weather.enabled && Weather.error.length > 0 && Weather.current !== null
                text: "Offline"
                color: Colors.error
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.caption
                font.weight: Appearance.fonts.weightMedium
            }
        }

        RowLayout {
            visible: Weather.enabled && Weather.current !== null
            Layout.fillWidth: true
            spacing: 12

            MaterialIcon {
                icon: Weather.current ? Weather.current.icon : "cloud"
                size: 60
                color: Colors.primary
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    text: Weather.current ? root.tempText(Weather.current.temp) : "--°"
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 64
                    font.weight: Appearance.fonts.weightLight
                }

                Text {
                    Layout.topMargin: -8
                    text: Weather.current ? Weather.current.text : ""
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 15
                    font.weight: Appearance.fonts.weightMedium
                }
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignBottom
                spacing: 3

                Text {
                    Layout.alignment: Qt.AlignRight
                    text: root.feelsLikeText()
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                }

                Text {
                    Layout.alignment: Qt.AlignRight
                    text: root.highLowText()
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                }
            }
        }

        ColumnLayout {
            visible: !Weather.enabled || Weather.current === null
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            Item { Layout.fillHeight: true }

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                icon: Weather.enabled && Weather.hasLocation
                    ? (Weather.loading ? "hourglass_empty" : "cloud_off")
                    : "edit_location_alt"
                size: 40
                color: Colors.on_surface_variant
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.weatherMessage()
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.secondary
                wrapMode: Text.WordWrap
            }

            Item { Layout.fillHeight: true }
        }

        Item {
            visible: Weather.enabled && Weather.current !== null
            Layout.fillHeight: true
        }

        RowLayout {
            visible: Weather.enabled && Weather.daily.length > 0
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: Weather.daily.slice(0, 5)

                ColumnLayout {
                    required property var modelData

                    Layout.fillWidth: true
                    spacing: 3

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: modelData.day
                        color: Colors.on_surface_variant
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.caption
                        font.weight: Appearance.fonts.weightMedium
                    }

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        icon: modelData.icon
                        size: 22
                        color: Colors.secondary
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 4

                        Text {
                            text: root.tempText(modelData.high)
                            color: Colors.on_surface
                            font.family: Appearance.fonts.ui
                            font.pixelSize: Appearance.fonts.caption
                            font.weight: Appearance.fonts.weightMedium
                        }

                        Text {
                            text: root.tempText(modelData.low)
                            color: Colors.on_surface_variant
                            font.family: Appearance.fonts.ui
                            font.pixelSize: Appearance.fonts.caption
                        }
                    }
                }
            }
        }
    }
}
