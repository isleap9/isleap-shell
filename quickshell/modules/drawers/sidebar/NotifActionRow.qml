import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Action pills for an expanded sidebar notification row: close, the
// notification's own actions (except the default one) and copy body.
Flow {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    required property var entry

    readonly property var actions: {
        // Restored entries persist actions without a live invoke target; hide
        // app action pills so they degrade to close/copy only.
        if (!root.entry || !root.entry.notification)
            return [];
        let source = [];
        try {
            source = Array.from(root.entry.actions ?? []);
        } catch (error) {
            source = [];
        }
        return source.filter(action => action && action.identifier !== "default");
    }

    spacing: screenTokens.spacing.xs
    height: implicitHeight

    component ActionPill: StyledRect {
        id: pill

        property string icon: ""
        property string label: ""
        signal clicked

        implicitWidth: pill.label.length > 0
            ? Math.min(Math.max(32, pillLabel.implicitWidth + 24), 160)
            : 32
        implicitHeight: 32
        radius: height / 2
        color: Colors.surface_container_highest
        antialiasing: true

        MaterialIcon {
            anchors.centerIn: parent
            visible: pill.icon !== ""
            icon: pill.icon
            size: 18
            color: Colors.on_surface_variant
        }

        Text {
            id: pillLabel
            anchors.centerIn: parent
            visible: pill.label.length > 0
            width: Math.max(0, parent.width - 20)
            text: pill.label
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.caption
            font.weight: Font.Medium
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
        }

        StateLayer {
            radius: pill.radius
            hovered: pillMouse.containsMouse
            pressed: pillMouse.pressed
        }

        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    ActionPill {
        icon: "close"
        onClicked: {
            if (root.entry && typeof root.entry.close === "function")
                root.entry.close();
        }
    }

    Repeater {
        model: root.actions

        delegate: ActionPill {
            required property var modelData

            label: modelData && modelData.text ? String(modelData.text) : "Action"
            onClicked: {
                if (root.entry && modelData)
                    root.entry.invokeAction(modelData);
            }
        }
    }

    ActionPill {
        icon: copyTimer.running ? "inventory" : "content_copy"
        onClicked: {
            const entry = root.entry;
            if (!entry || !entry.body)
                return;
            Quickshell.clipboardText = entry.body;
            copyTimer.restart();
        }
    }

    Timer {
        id: copyTimer
        interval: 3000
    }
}
