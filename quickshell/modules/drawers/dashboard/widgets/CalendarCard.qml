import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../common"

// Month calendar card matching the reference: circle text nav buttons,
// 12pt weekday header, Sunday-first month grid with 12pt day numbers, dimmed
// adjacent-month days and a Sun-shaped primary highlight behind today.
StyledRect {
    id: root

    property bool paneActive: true

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()
    property date today: new Date()

    property real animTranslate: 0
    property real animOpacity: 1
    property int animDirection: 1
    property int pendingYear: 0
    property int pendingMonth: 0

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]
    readonly property var weekdayNames: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    readonly property bool viewingCurrentMonth: root.viewYear === root.today.getFullYear()
        && root.viewMonth === root.today.getMonth()

    readonly property var monthData: {
        const first = new Date(root.viewYear, root.viewMonth, 1);
        const offset = first.getDay();
        const daysInMonth = new Date(root.viewYear, root.viewMonth + 1, 0).getDate();
        const weeks = Math.ceil((offset + daysInMonth) / 7);
        const cells = [];
        const todayYear = root.today.getFullYear();
        const todayMonth = root.today.getMonth();
        const todayDate = root.today.getDate();
        for (let i = 0; i < weeks * 7; i++) {
            const date = new Date(root.viewYear, root.viewMonth, 1 - offset + i);
            const weekday = date.getDay();
            cells.push({
                day: date.getDate(),
                inMonth: date.getMonth() === root.viewMonth && date.getFullYear() === root.viewYear,
                weekend: weekday === 0 || weekday === 6,
                today: date.getFullYear() === todayYear && date.getMonth() === todayMonth && date.getDate() === todayDate
            });
        }
        return { weeks: weeks, cells: cells };
    }

    function changeMonth(step: int): void {
        if (monthAnim.running)
            return;
        const target = new Date(root.viewYear, root.viewMonth + step, 1);
        const dir = target > new Date(root.viewYear, root.viewMonth, 1) ? -1 : 1;
        root.animateTo(target.getFullYear(), target.getMonth(), dir);
    }

    function goToday(): void {
        if (monthAnim.running || root.viewingCurrentMonth)
            return;
        const now = new Date();
        const current = new Date(root.viewYear, root.viewMonth, 1);
        const target = new Date(now.getFullYear(), now.getMonth(), 1);
        const dir = target > current ? -1 : 1;
        root.animateTo(now.getFullYear(), now.getMonth(), dir);
    }

    function animateTo(year: int, month: int, direction: int): void {
        root.pendingYear = year;
        root.pendingMonth = month;
        root.animDirection = direction;
        monthAnim.restart();
    }

    radius: 28
    color: Colors.surface_container
    implicitHeight: inner.implicitHeight + 16 * 2

    onTodayChanged: {
        if (root.viewingCurrentMonth) {
            root.viewYear = root.today.getFullYear();
            root.viewMonth = root.today.getMonth();
        }
    }

    SequentialAnimation {
        id: monthAnim

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "animTranslate"
                to: 28 * root.animDirection
                duration: 150
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.fastEffectsCurve
            }
            NumberAnimation {
                target: root
                property: "animOpacity"
                to: 0
                duration: 150
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.fastEffectsCurve
            }
        }
        ScriptAction {
            script: {
                root.viewYear = root.pendingYear;
                root.viewMonth = root.pendingMonth;
                root.animTranslate = -28 * root.animDirection;
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "animTranslate"
                to: 0
                duration: 250
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.defaultEffectsCurve
            }
            NumberAnimation {
                target: root
                property: "animOpacity"
                to: 1
                duration: 250
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.defaultEffectsCurve
            }
        }
    }

    Timer {
        interval: 60000
        repeat: true
        running: root.visible
        onTriggered: root.today = new Date()
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (event.angleDelta.y > 0)
                root.changeMonth(-1);
            else if (event.angleDelta.y < 0)
                root.changeMonth(1);
        }
    }

    Item {
        anchors.fill: parent
        anchors.margins: 16

        ColumnLayout {
            id: inner

            anchors.fill: parent
            spacing: 4

            RowLayout {
                id: monthNavigationRow

                Layout.fillWidth: true
                spacing: 4

                DashIconButton {
                    type: DashIconButton.Text
                    isRound: true
                    icon: "chevron_left"
                    iconSize: 15
                    iconWeight: 700
                    padding: 8
                    onClicked: root.changeMonth(-1)
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    implicitWidth: monthLabel.implicitWidth + 32
                    implicitHeight: monthLabel.implicitHeight + 8

                    DashState {
                        anchors.fill: parent
                        radius: 20
                        color: Colors.primary
                        disabled: root.viewingCurrentMonth || monthAnim.running
                        onClicked: root.goToday()
                    }

                    DText {
                        id: monthLabel

                        anchors.centerIn: parent
                        opacity: root.animOpacity
                        transform: Translate { x: root.animTranslate }
                        text: root.monthNames[root.viewMonth] + " " + root.viewYear
                        color: Colors.primary
                        size: 14
                        weight: Font.Medium
                    }
                }

                DashIconButton {
                    type: DashIconButton.Text
                    isRound: true
                    icon: "chevron_right"
                    iconSize: 15
                    iconWeight: 700
                    padding: 8
                    onClicked: root.changeMonth(1)
                }
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: weekdayRow.implicitHeight

                Row {
                    id: weekdayRow
                    anchors.fill: parent

                    Repeater {
                        model: root.weekdayNames

                        Item {
                            id: weekdayCell

                            required property int index
                            required property string modelData

                            width: weekdayRow.width / 7
                            height: weekdayLabel.implicitHeight

                            DText {
                                id: weekdayLabel
                                anchors.centerIn: parent
                                text: weekdayCell.modelData
                                size: 12
                                weight: Font.Medium
                                color: weekdayCell.index === 0 || weekdayCell.index === 6 ? Colors.tertiary : Colors.on_surface
                            }
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: dayGrid.implicitHeight
                clip: false

                DText {
                    id: dayMetric
                    visible: false
                    text: "30"
                    size: 12
                }

                Grid {
                    id: dayGrid

                    width: parent.width
                    columns: 7
                    columnSpacing: 3
                    rowSpacing: 3
                    opacity: root.animOpacity
                    transform: Translate { x: root.animTranslate }

                    Repeater {
                        model: root.monthData.cells

                        Item {
                            id: dayCell

                            required property var modelData

                            readonly property real cellWidth: (dayGrid.width - 6 * 3) / 7
                            readonly property real cellHeight: dayMetric.implicitHeight + 8
                            readonly property real shapeSize: cellHeight + 8

                            width: cellWidth
                            height: cellHeight

                            M3Shape {
                                visible: dayCell.modelData.today
                                x: (dayCell.cellWidth - dayCell.shapeSize) / 2
                                y: -5
                                implicitSize: dayCell.shapeSize
                                shape: "Sunny"
                                color: Colors.primary
                            }

                            DText {
                                anchors.centerIn: parent
                                text: dayCell.modelData.day
                                color: dayCell.modelData.today
                                    ? Colors.on_primary
                                    : (dayCell.modelData.weekend ? Colors.tertiary : Colors.on_surface_variant)
                                size: 12
                                opacity: dayCell.modelData.inMonth || dayCell.modelData.today ? 1 : 0.4
                            }
                        }
                    }
                }
            }
        }
    }
}
