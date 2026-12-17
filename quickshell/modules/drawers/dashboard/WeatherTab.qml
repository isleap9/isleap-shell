import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Weather tab: current conditions, sunrise/sunset, humidity/feels-like/wind
// detail cards and a 7-day forecast from Open-Meteo.
Item {
    id: root

    readonly property bool hasData: Weather.enabled && Weather.current !== null
    readonly property var today: Weather.daily && Weather.daily.length > 0 ? Weather.daily[0] : null
    readonly property var weekdays: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    readonly property var months: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    implicitWidth: 824
    implicitHeight: root.hasData ? content.implicitHeight : placeholder.implicitHeight + 40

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

    function percentText(value): string {
        if (value === null || value === undefined || !isFinite(Number(value)))
            return "--";
        return Math.round(Number(value)) + "%";
    }

    function windText(): string {
        if (!Weather.current || !isFinite(Number(Weather.current.windSpeed)))
            return "--";
        return Math.round(Number(Weather.current.windSpeed)) + " " + Weather.windUnit;
    }

    function dateLine(): string {
        const now = new Date();
        return root.weekdays[now.getDay()] + ", " + root.months[now.getMonth()] + " " + now.getDate();
    }

    function message(): string {
        if (!Weather.enabled)
            return "Weather is disabled — enable it in Settings → Dashboard";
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

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        visible: root.hasData
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            ColumnLayout {
                spacing: 0

                Text {
                    text: Weather.cityLabel
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 22
                    font.weight: Font.DemiBold
                }

                Text {
                    text: root.dateLine()
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.caption
                }
            }

            Item { Layout.fillWidth: true }

            Row {
                spacing: 20

                WeatherStat {
                    icon: "wb_twilight"
                    label: "Sunrise"
                    value: root.today ? (root.today.sunrise || "--:--") : "--:--"
                }

                WeatherStat {
                    icon: "bedtime"
                    label: "Sunset"
                    value: root.today ? (root.today.sunset || "--:--") : "--:--"
                }
            }
        }

        StyledRect {
            Layout.fillWidth: true
            implicitHeight: 110
            radius: Appearance.radii.cardLarge
            color: Colors.surface_container

            RowLayout {
                anchors.centerIn: parent
                spacing: 18

                MaterialIcon {
                    icon: Weather.current ? Weather.current.icon : "cloud"
                    size: 66
                    color: Colors.secondary
                }

                ColumnLayout {
                    spacing: -10

                    Text {
                        text: Weather.current ? root.tempText(Weather.current.temp) : "--°"
                        color: Colors.primary
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 56
                        font.weight: Appearance.fonts.weightLight
                        lineHeight: 0.95
                    }

                    Text {
                        Layout.leftMargin: 4
                        text: Weather.current ? Weather.current.text : ""
                        color: Colors.on_surface_variant
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 15
                        font.weight: Appearance.fonts.weightMedium
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            DetailCard {
                icon: "water_drop"
                label: "Humidity"
                value: Weather.current ? root.percentText(Weather.current.humidity) : "--"
                accent: Colors.secondary
            }

            DetailCard {
                icon: "thermostat"
                label: "Feels like"
                value: Weather.current ? root.tempWithUnit(Weather.current.feelsLike) : "--"
                accent: Colors.primary
            }

            DetailCard {
                icon: "air"
                label: "Wind"
                value: root.windText()
                accent: Colors.tertiary
            }
        }

        Text {
            Layout.topMargin: 2
            Layout.leftMargin: 2
            visible: Weather.daily.length > 0
            text: "7-day forecast"
            color: Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: 13
            font.weight: Appearance.fonts.weightMedium
        }

        RowLayout {
            Layout.fillWidth: true
            visible: Weather.daily.length > 0
            spacing: 8

            Repeater {
                model: Weather.daily.slice(0, 7)

                StyledRect {
                    id: forecastCard

                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: 96
                    radius: 18
                    color: Colors.surface_container

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 1

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: forecastCard.modelData.day
                            color: Colors.primary
                            font.family: Appearance.fonts.ui
                            font.pixelSize: 12
                            font.weight: Appearance.fonts.weightMedium
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: forecastCard.modelData.shortDate || ""
                            color: Colors.on_surface_variant
                            font.family: Appearance.fonts.ui
                            font.pixelSize: 10
                            opacity: 0.75
                        }

                        MaterialIcon {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 2
                            Layout.bottomMargin: 2
                            icon: forecastCard.modelData.icon
                            size: 22
                            color: Colors.secondary
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.tempText(forecastCard.modelData.high) + " / " + root.tempText(forecastCard.modelData.low)
                            color: Colors.tertiary
                            font.family: Appearance.fonts.ui
                            font.pixelSize: 11
                            font.weight: Appearance.fonts.weightMedium
                        }
                    }
                }
            }
        }
    }

    ColumnLayout {
        id: placeholder

        anchors.centerIn: parent
        width: Math.min(420, parent.width)
        visible: !root.hasData
        spacing: 10

        MaterialIcon {
            Layout.alignment: Qt.AlignHCenter
            icon: Weather.enabled && Weather.hasLocation ? "cloud_off" : "edit_location_alt"
            size: 44
            color: Colors.on_surface_variant
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.message()
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.secondary
            wrapMode: Text.WordWrap
        }
    }

    component WeatherStat: Row {
        id: stat

        property string icon: ""
        property string label: ""
        property string value: ""

        spacing: 8

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            icon: stat.icon
            size: 26
            color: Colors.tertiary
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Text {
                text: stat.label
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: 11
            }

            Text {
                text: stat.value
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: 12
                font.weight: Appearance.fonts.weightMedium
            }
        }
    }

    component DetailCard: StyledRect {
        id: detail

        property string icon: ""
        property string label: ""
        property string value: ""
        property color accent: Colors.primary

        Layout.fillWidth: true
        implicitHeight: 58
        radius: 18
        color: Colors.surface_container

        Row {
            anchors.centerIn: parent
            spacing: 10

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                icon: detail.icon
                size: 24
                color: detail.accent
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Text {
                    text: detail.label
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 11
                    opacity: 0.8
                }

                Text {
                    text: detail.value
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 12
                    font.weight: Appearance.fonts.weightMedium
                }
            }
        }
    }
}
