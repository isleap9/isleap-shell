import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Month calendar card on the main dashboard tab (Monday-first). Chevrons or
// the scroll wheel change the month; clicking the month name returns to the
// current month. Today is highlighted with a primary circle.
StyledRect {
    id: root

    radius: Appearance.radii.card
    color: Colors.surface_container

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()
    property date today: new Date()

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]
    readonly property var weekdayNames: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    readonly property bool viewingCurrentMonth: root.viewYear === root.today.getFullYear()
        && root.viewMonth === root.today.getMonth()

    readonly property var cells: {
        const first = new Date(root.viewYear, root.viewMonth, 1);
        const offset = (first.getDay() + 6) % 7;
        const out = [];
        for (let i = 0; i < 42; i++) {
            const d = new Date(root.viewYear, root.viewMonth, 1 - offset + i);
            const weekday = d.getDay();
            out.push({
                day: d.getDate(),
                inMonth: d.getMonth() === root.viewMonth && d.getFullYear() === root.viewYear,
                weekend: weekday === 0 || weekday === 6,
                today: d.getFullYear() === root.today.getFullYear()
                    && d.getMonth() === root.today.getMonth()
                    && d.getDate() === root.today.getDate()
            });
        }
        return out;
    }

    function changeMonth(step: int): void {
        const next = new Date(root.viewYear, root.viewMonth + step, 1);
        root.viewYear = next.getFullYear();
        root.viewMonth = next.getMonth();
    }

    function goToday(): void {
        const now = new Date();
        root.viewYear = now.getFullYear();
        root.viewMonth = now.getMonth();
    }

    onTodayChanged: {
        if (root.viewingCurrentMonth) {
            root.viewYear = root.today.getFullYear();
            root.viewMonth = root.today.getMonth();
        }
    }

    Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: root.today = new Date()
    }

    WheelHandler {
        onWheel: event => {
            if (event.angleDelta.y > 0)
                root.changeMonth(-1);
            else if (event.angleDelta.y < 0)
                root.changeMonth(1);
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 2

        RowLayout {
            Layout.fillWidth: true
            spacing: 2

            NavButton {
                icon: "chevron_left"
                onClicked: root.changeMonth(-1)
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: 26

                StateLayer {
                    radius: 13
                    tint: Colors.primary
                    hovered: monthMouse.containsMouse
                    pressed: monthMouse.pressed
                }

                Text {
                    anchors.centerIn: parent
                    text: root.monthNames[root.viewMonth] + " " + root.viewYear
                    color: Colors.primary
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 14
                    font.weight: Appearance.fonts.weightMedium
                }

                MouseArea {
                    id: monthMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goToday()
                }
            }

            NavButton {
                icon: "chevron_right"
                onClicked: root.changeMonth(1)
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: 18

            Row {
                anchors.fill: parent

                Repeater {
                    model: root.weekdayNames

                    Text {
                        required property int index
                        required property string modelData
                        width: parent.width / 7
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: modelData
                        color: index >= 5 ? Colors.tertiary : Colors.on_surface
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 11
                        font.weight: Appearance.fonts.weightMedium
                    }
                }
            }
        }

        Grid {
            id: dayGrid

            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 7
            spacing: 0

            Repeater {
                model: root.cells

                Item {
                    id: dayCell

                    required property var modelData

                    width: dayGrid.width / 7
                    height: dayGrid.height / 6

                    Rectangle {
                        anchors.centerIn: parent
                        width: 24
                        height: 24
                        radius: 12
                        color: Colors.primary
                        visible: dayCell.modelData.today
                    }

                    Text {
                        anchors.centerIn: parent
                        text: dayCell.modelData.day
                        color: dayCell.modelData.today
                            ? Colors.on_primary
                            : (dayCell.modelData.weekend ? Colors.tertiary : Colors.on_surface_variant)
                        opacity: dayCell.modelData.inMonth || dayCell.modelData.today ? 1 : 0.35
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 12
                        font.weight: dayCell.modelData.today
                            ? Appearance.fonts.weightMedium
                            : Appearance.fonts.weightRegular
                    }
                }
            }
        }
    }

    component NavButton: Item {
        id: nav

        property string icon: ""
        signal clicked

        implicitWidth: 26
        implicitHeight: 26

        MaterialIcon {
            anchors.centerIn: parent
            icon: nav.icon
            size: 18
            color: Colors.on_surface_variant
        }

        StateLayer {
            radius: 13
            hovered: navMouse.containsMouse
            pressed: navMouse.pressed
        }

        MouseArea {
            id: navMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: nav.clicked()
        }
    }
}
