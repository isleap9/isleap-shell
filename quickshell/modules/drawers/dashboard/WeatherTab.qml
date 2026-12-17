import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "common"

// Weather tab matching the reference: header with 28pt city + date and
// sunrise/sunset stats, a 56px-radius hero card with 108pt condition icon and
// 56pt temperature, three 60px detail cards, and seven 16px-radius forecast
// cards with min / max temperatures.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property bool paneActive: true

    readonly property bool hasData: Weather.enabled && Weather.current !== null
    readonly property var today: Weather.daily && Weather.daily.length > 0 ? Weather.daily[0] : null
    readonly property var weekdays: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    readonly property var months: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    implicitWidth: root.hasData ? Math.max(layout.implicitWidth, 840) : 840
    implicitHeight: root.hasData ? layout.implicitHeight : placeholder.implicitHeight + 40

    onPaneActiveChanged: {
        if (root.paneActive && Weather.enabled)
            Weather.ensureFresh(false);
    }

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
            const city = String(screenCfg.dashboard.weather.city || "").trim();
            return city.length > 0 ? "Resolving " + city + "…" : "Set a city in Settings → Dashboard";
        }
        if (Weather.loading)
            return "Loading forecast…";
        if (Weather.error.length > 0)
            return Weather.error;
        return "No forecast yet";
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        opacity: root.hasData ? 1 : 0
        visible: opacity > 0.001
        spacing: 12

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        RowLayout {
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.fillWidth: true

            Column {
                spacing: 4

                DText {
                    text: Weather.cityLabel
                    size: 28
                    weight: Font.DemiBold
                    color: Colors.on_surface
                }

                DText {
                    text: root.dateLine()
                    size: 12
                    color: Colors.on_surface_variant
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
            implicitHeight: bigInfoRow.implicitHeight + 8
            radius: 56
            color: Colors.surface_container

            RowLayout {
                id: bigInfoRow

                anchors.centerIn: parent
                spacing: 20

                DIcon {
                    Layout.alignment: Qt.AlignVCenter
                    icon: Weather.current ? Weather.current.icon : "cloud"
                    size: 36 * 3
                    color: Colors.secondary
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: -8

                    DText {
                        text: Weather.current ? root.tempText(Weather.current.temp) : "--°"
                        size: 28 * 2
                        weight: Font.Medium
                        color: Colors.primary
                        animate: true
                    }

                    DText {
                        Layout.leftMargin: 4
                        text: Weather.current ? Weather.current.text : ""
                        size: 14
                        color: Colors.on_surface_variant
                        animate: true
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            DetailCard {
                icon: "water_drop"
                label: "Humidity"
                value: Weather.current ? root.percentText(Weather.current.humidity) : "--"
                colour: Colors.secondary
            }

            DetailCard {
                icon: "thermostat"
                label: "Feels like"
                value: Weather.current ? root.tempWithUnit(Weather.current.feelsLike) : "--"
                colour: Colors.primary
            }

            DetailCard {
                icon: "air"
                label: "Wind"
                value: root.windText()
                colour: Colors.tertiary
            }
        }

        DText {
            Layout.topMargin: 12
            Layout.leftMargin: 12
            visible: forecastRepeater.count > 0
            text: "7-day forecast"
            size: 14
            weight: Font.DemiBold
            color: Colors.on_surface
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Repeater {
                id: forecastRepeater
                model: Weather.daily.slice(0, 7)

                StyledRect {
                    id: forecastItem

                    required property int index
                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: forecastColumn.implicitHeight + 12 * 2
                    radius: 16
                    color: Colors.surface_container

                    ColumnLayout {
                        id: forecastColumn

                        anchors.centerIn: parent
                        spacing: 8

                        DText {
                            Layout.alignment: Qt.AlignHCenter
                            text: forecastItem.index === 0 ? "Today" : (forecastItem.modelData.day || "")
                            size: 14
                            weight: Font.DemiBold
                            color: Colors.primary
                        }

                        DText {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: -4
                            text: forecastItem.modelData.shortDate || ""
                            size: 12
                            color: Colors.on_surface_variant
                            opacity: 0.7
                        }

                        DIcon {
                            Layout.alignment: Qt.AlignHCenter
                            icon: forecastItem.modelData.icon
                            size: 36
                            color: Colors.secondary
                        }

                        DText {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.tempText(forecastItem.modelData.low) + " / " + root.tempText(forecastItem.modelData.high)
                            size: 12
                            weight: Font.DemiBold
                            color: Colors.tertiary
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
        opacity: root.hasData ? 0 : 1
        visible: opacity > 0.001
        spacing: 12

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        DIcon {
            Layout.alignment: Qt.AlignHCenter
            icon: Weather.enabled && Weather.hasLocation ? "cloud_off" : "edit_location_alt"
            size: 36
            color: Colors.on_surface_variant
        }

        DText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.message()
            size: 12
            color: Colors.on_surface_variant
            wrapMode: Text.WordWrap
        }
    }

    component WeatherStat: Row {
        id: stat

        property string icon: ""
        property string label: ""
        property string value: ""

        spacing: 8

        DIcon {
            anchors.verticalCenter: parent.verticalCenter
            icon: stat.icon
            size: 36
            color: Colors.tertiary
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter

            DText {
                text: stat.label
                size: 12
                color: Colors.on_surface_variant
            }

            DText {
                text: stat.value
                size: 12
                weight: Font.DemiBold
                color: Colors.on_surface
            }
        }
    }

    component DetailCard: StyledRect {
        id: detail

        property string icon: ""
        property string label: ""
        property string value: ""
        property color colour: Colors.primary

        Layout.fillWidth: true
        Layout.preferredHeight: 60
        radius: 12
        color: Colors.surface_container

        Row {
            anchors.centerIn: parent
            spacing: 12

            DIcon {
                anchors.verticalCenter: parent.verticalCenter
                icon: detail.icon
                size: 24
                color: detail.colour
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter

                DText {
                    text: detail.label
                    size: 12
                    color: Colors.on_surface
                    opacity: 0.7
                }

                DText {
                    text: detail.value
                    size: 12
                    weight: Font.DemiBold
                    color: Colors.on_surface
                }
            }
        }
    }
}
