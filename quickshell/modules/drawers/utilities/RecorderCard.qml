pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../../../services/RecorderFormat.js" as RecorderFormat

// Screen recorder card: mode picker, live recording controls and the saved
// recordings list when idle.
StyledRect {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property bool active: false
    property string mode: "fullscreen"
    property bool menuOpen: false

    readonly property var modes: [
        { id: "fullscreen", label: "Fullscreen" },
        { id: "region", label: "Region" },
        { id: "fullscreen-sound", label: "Fullscreen with sound" },
        { id: "region-sound", label: "Region with sound" }
    ]
    readonly property string modeLabel: {
        const match = root.modes.find(item => item.id === root.mode);
        return match ? match.label : "Fullscreen";
    }
    readonly property string statusText: Recorder.paused ? "Paused" : Recorder.running ? "Running..." : "Ready"

    implicitHeight: layout.implicitHeight + 32
    radius: screenTokens.radii.card
    color: Colors.surface_container

    Behavior on implicitHeight {
        Anim {
            type: Anim.DefaultSpatial
        }
    }

    Connections {
        target: Recorder

        function onRunningChanged(): void {
            root.menuOpen = false;
            if (!Recorder.running)
                list.refresh();
        }
    }

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            StyledRect {
                implicitWidth: 40
                implicitHeight: 40
                radius: 20
                color: Recorder.running ? Colors.secondary : Colors.secondary_container

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: "screen_record"
                    size: 22
                    color: Recorder.running ? Colors.on_secondary : Colors.on_secondary_container
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: "Screen recorder"
                    color: Colors.on_surface
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 15
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Text {
                    Layout.fillWidth: true
                    text: root.statusText
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.secondary
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }

            StyledRect {
                id: modeButton

                implicitWidth: modeButtonRow.implicitWidth + 20
                implicitHeight: 32
                radius: 16
                color: Colors.surface_container_high
                opacity: Recorder.running ? 0.45 : 1

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }

                Row {
                    id: modeButtonRow

                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.modeLabel
                        color: Colors.on_surface
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.caption
                        font.weight: Font.Medium
                    }

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: root.menuOpen ? "expand_less" : "expand_more"
                        size: 18
                        color: Colors.on_surface_variant
                    }
                }

                StateLayer {
                    radius: 16
                    hovered: modeMouse.containsMouse
                    pressed: modeMouse.pressed
                }

                MouseArea {
                    id: modeMouse

                    anchors.fill: parent
                    enabled: !Recorder.running
                    hoverEnabled: !Recorder.running
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.menuOpen = !root.menuOpen
                }
            }
        }

        ColumnLayout {
            visible: root.menuOpen && !Recorder.running
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: root.modes

                delegate: StyledRect {
                    id: option

                    required property var modelData
                    readonly property string modeId: modelData.id
                    readonly property string modeLabel: modelData.label

                    Layout.fillWidth: true
                    implicitHeight: 32
                    radius: 10
                    color: root.mode === option.modeId
                        ? Colors.secondary_container
                        : Colors.surface_container_high

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: option.modeLabel
                        color: root.mode === option.modeId
                            ? Colors.on_secondary_container
                            : Colors.on_surface
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.secondary
                        font.weight: root.mode === option.modeId ? Font.Medium : Font.Normal
                    }

                    StateLayer {
                        radius: 10
                        hovered: optionMouse.containsMouse
                        pressed: optionMouse.pressed
                    }

                    MouseArea {
                        id: optionMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.mode = option.modeId;
                            root.menuOpen = false;
                            Recorder.start(RecorderFormat.recordModeArgs(option.modeId));
                        }
                    }
                }
            }
        }

        RecordingsList {
            id: list

            visible: !Recorder.running
            Layout.fillWidth: true
            active: root.active
        }

        RowLayout {
            visible: Recorder.running
            Layout.fillWidth: true
            spacing: 10

            StyledRect {
                id: badge

                implicitWidth: badgeText.implicitWidth + 20
                implicitHeight: 28
                radius: 14
                color: Recorder.paused ? Colors.tertiary : Colors.error

                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: Recorder.paused ? "PAUSED" : "REC"
                    color: Recorder.paused ? Colors.on_tertiary : Colors.on_error
                    font.family: screenTokens.fonts.mono
                    font.pixelSize: screenTokens.fonts.caption
                    font.weight: Font.Bold
                }

                SequentialAnimation on opacity {
                    running: Recorder.running
                    loops: Animation.Infinite

                    Anim {
                        from: 1
                        to: 0.45
                        type: Anim.DefaultEffects
                    }
                    Anim {
                        from: 0.45
                        to: 1
                        type: Anim.DefaultEffects
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: "Recording for " + RecorderFormat.formatElapsed(Recorder.elapsed)
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
                font.weight: Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            IconButton {
                icon: Recorder.paused ? "play_arrow" : "pause"
                diameter: 36
                iconSize: 20
                background: Colors.surface_container_highest
                foreground: Colors.on_surface
                onClicked: Recorder.togglePause()
            }

            IconButton {
                icon: "stop"
                diameter: 36
                iconSize: 20
                background: Colors.error_container
                foreground: Colors.on_error_container
                onClicked: Recorder.stop()
            }
        }
    }
}
