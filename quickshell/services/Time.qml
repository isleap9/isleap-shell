pragma Singleton

import QtQuick
import Quickshell

// One-second ticker and formatted clock components shared by services.
Singleton {
    id: root

    property date date: new Date()

    readonly property int hours: date.getHours()
    readonly property int minutes: date.getMinutes()
    readonly property int seconds: date.getSeconds()
    readonly property string hourStr: String(root.hours).padStart(2, "0")
    readonly property string minuteStr: String(root.minutes).padStart(2, "0")
    readonly property string amPmStr: root.hours < 12 ? "AM" : "PM"
    readonly property string timeStr: Units.clockTime(root.date)

    function format(pattern: string): string {
        const h12 = root.hours % 12 || 12;
        return String(pattern)
            .replace(/HH/g, String(root.hours).padStart(2, "0"))
            .replace(/hh/g, String(h12).padStart(2, "0"))
            .replace(/mm/g, root.minuteStr)
            .replace(/ss/g, String(root.seconds).padStart(2, "0"))
            .replace(/A/g, root.amPmStr)
            .replace(/a/g, root.amPmStr.toLowerCase());
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.date = new Date()
    }
}
