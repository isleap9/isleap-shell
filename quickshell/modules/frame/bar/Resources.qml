import QtQuick
import qs.components
import qs.services

// Compact bar module: CPU and RAM percentages as two small rings.
Item {
    id: root

    property bool vertical: false

    implicitWidth: root.vertical ? 24 : 52
    implicitHeight: root.vertical ? 52 : 24

    Grid {
        anchors.centerIn: parent
        columns: root.vertical ? 1 : 2
        spacing: 4

        RingGauge {
            width: 24
            height: 24
            thickness: 3
            labelSize: 8
            value: SysMon.cpuPercent
            progressColor: Colors.primary
            trackColor: Colors.surface_container_highest
        }

        RingGauge {
            width: 24
            height: 24
            thickness: 3
            labelSize: 8
            value: SysMon.ramPercent
            progressColor: Colors.secondary
            trackColor: Colors.surface_container_highest
        }
    }
}
