import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Expanded notification action row: close pill, notification action pills and
// a copy-body pill. Matches the Caelestia notification card layout.
Row {
    id: root


    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var actions: []
    property string body: ""
    property bool expanded: false
    readonly property int actionHeight: 32

    signal closeRequested(bool dismissNotification)

    spacing: screenTokens.spacing.xs
    height: actionHeight
    opacity: root.expanded ? 1 : 0
    enabled: root.expanded
    visible: opacity > 0.001

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    NotifActionButton {
        width: root.actions.length === 0 ? (root.width - root.spacing) / 2 : root.actionHeight
        height: root.actionHeight
        icon: "close"
        onClicked: root.closeRequested(true)
    }

    Repeater {
        model: root.actions

        delegate: NotifActionButton {
            required property var modelData
            required property int index

            width: root.actions.length > 0
                ? Math.max(0, (root.width
                    - root.actionHeight * 2
                    - root.spacing * (root.actions.length + 1)) / root.actions.length)
                : 0
            height: root.actionHeight
            label: modelData ? (modelData.text || "") : ""
            onClicked: {
                if (modelData)
                    modelData.invoke();
                root.closeRequested(false);
            }
        }
    }

    NotifActionButton {
        width: root.actions.length === 0 ? (root.width - root.spacing) / 2 : root.actionHeight
        height: root.actionHeight
        icon: copyTimer.running ? "check" : "content_copy"
        onClicked: {
            if (root.body.length > 0)
                Quickshell.clipboardText = root.body;
            copyTimer.restart();
        }
    }

    Timer {
        id: copyTimer
        interval: 3000
    }
}
