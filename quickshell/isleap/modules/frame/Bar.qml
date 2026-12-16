pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import "bar"

// Bar rendered inside the frame along Config.bar.edge. Modules come from
// Config.bar.modules in order, minus anything listed in Config.bar.disabled.
Item {
    id: root

    anchors.fill: parent

    required property ShellScreen screen
    required property string edge
    required property int thickness

    property bool launcherOpen: false

    signal sectionRequested(string section)
    signal launcherRequested
    signal powerRequested

    readonly property bool vertical: edge === "left" || edge === "right"

    readonly property var enabledModules: {
        const known = ["launcher", "workspaces", "activeWindow", "spacer", "status", "clock", "power"];
        const disabled = Config.bar.disabled ?? [];
        return (Config.bar.modules ?? []).filter(name => known.includes(name) && !disabled.includes(name));
    }

    readonly property real stripX: edge === "right" ? width - thickness : 0
    readonly property real stripY: edge === "bottom" ? height - thickness : 0
    readonly property real stripWidth: vertical ? thickness : width
    readonly property real stripHeight: vertical ? height : thickness

    Item {
        id: strip
        x: root.stripX
        y: root.stripY
        width: root.stripWidth
        height: root.stripHeight

        GridLayout {
            anchors.fill: parent
            anchors.margins: 6
            columns: root.vertical ? 1 : Math.max(1, moduleRepeater.count)
            rows: root.vertical ? Math.max(1, moduleRepeater.count) : 1
            columnSpacing: 8
            rowSpacing: 8

            Repeater {
                id: moduleRepeater
                model: root.enabledModules

                delegate: Item {
                    id: moduleHolder

                    required property string modelData
                    readonly property bool isSpacer: modelData === "spacer"

                    implicitWidth: moduleLoader.item ? moduleLoader.item.implicitWidth : 0
                    implicitHeight: moduleLoader.item ? moduleLoader.item.implicitHeight : 0

                    Layout.fillWidth: !root.vertical && isSpacer
                    Layout.fillHeight: root.vertical && isSpacer
                    Layout.alignment: root.vertical ? Qt.AlignHCenter : Qt.AlignVCenter

                    Loader {
                        id: moduleLoader
                        anchors.fill: parent
                        sourceComponent: {
                            switch (moduleHolder.modelData) {
                            case "launcher":
                                return launcherComp;
                            case "workspaces":
                                return workspacesComp;
                            case "activeWindow":
                                return activeWindowComp;
                            case "spacer":
                                return spacerComp;
                            case "status":
                                return statusComp;
                            case "clock":
                                return clockComp;
                            case "power":
                                return powerComp;
                            default:
                                return null;
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: launcherComp
        LauncherButton {
            active: root.launcherOpen
            onClicked: root.launcherRequested()
        }
    }

    Component {
        id: workspacesComp
        Workspaces {
            screen: root.screen
            vertical: root.vertical
        }
    }

    Component {
        id: activeWindowComp
        ActiveWindow {}
    }

    Component {
        id: spacerComp
        Item {}
    }

    Component {
        id: statusComp
        StatusCapsule {
            vertical: root.vertical
            onSectionRequested: section => root.sectionRequested(section)
        }
    }

    Component {
        id: clockComp
        BarClock {
            vertical: root.vertical
        }
    }

    Component {
        id: powerComp
        PowerButton {
            onClicked: root.powerRequested()
        }
    }
}
