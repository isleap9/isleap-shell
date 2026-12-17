import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

ColumnLayout {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var client: null

    readonly property var ipc: root.client && root.client.lastIpcObject ? root.client.lastIpcObject : ({})

    anchors.fill: parent
    spacing: 2

    Text {
        Layout.fillWidth: true
        Layout.leftMargin: 20
        Layout.rightMargin: 20
        Layout.topMargin: 24
        text: root.client?.title ?? "No active client"
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        horizontalAlignment: Text.AlignHCenter
        color: Colors.on_surface
        font.family: screenTokens.fonts.ui
        font.pixelSize: 18
        font.weight: screenTokens.fonts.weightMedium
    }

    Text {
        Layout.fillWidth: true
        Layout.leftMargin: 20
        Layout.rightMargin: 20
        text: root.ipc.class ?? ""
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        color: Colors.tertiary
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.body
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        Layout.leftMargin: 32
        Layout.rightMargin: 32
        Layout.topMargin: 10
        Layout.bottomMargin: 8
        color: Colors.secondary
    }

    Detail {
        icon: "location_on"
        color: Colors.primary
        text: {
            const addr = root.client?.address;
            return addr ? "Address: 0x" + addr : "Address: unknown";
        }
    }

    Detail {
        icon: "location_searching"
        text: {
            const at = root.ipc.at;
            return "Position: " + (at?.[0] ?? -1) + ", " + (at?.[1] ?? -1);
        }
    }

    Detail {
        icon: "resize"
        color: Colors.tertiary
        text: {
            const size = root.ipc.size;
            return "Size: " + (size?.[0] ?? -1) + " x " + (size?.[1] ?? -1);
        }
    }

    Detail {
        icon: "workspaces"
        color: Colors.secondary
        text: root.client?.workspace
            ? "Workspace: " + root.client.workspace.name
            : "Workspace: unknown"
    }

    Detail {
        icon: "desktop_windows"
        text: {
            const mon = root.client?.monitor;
            if (!mon)
                return "Monitor: unknown";
            return "Monitor: " + mon.name + " (" + mon.id + ") at " + mon.x + ", " + mon.y;
        }
    }

    Detail {
        icon: "page_header"
        color: Colors.tertiary
        text: root.ipc.initialTitle
            ? "Initial title: " + root.ipc.initialTitle
            : "Initial title: unknown"
    }

    Detail {
        icon: "category"
        text: root.ipc.initialClass
            ? "Initial class: " + root.ipc.initialClass
            : "Initial class: unknown"
    }

    Detail {
        icon: "account_tree"
        color: Colors.primary
        text: "Process id: " + String(root.ipc.pid ?? -1)
    }

    Detail {
        icon: "picture_in_picture_center"
        color: Colors.secondary
        text: root.ipc.floating ? "Floating: yes" : "Floating: no"
    }

    Detail {
        icon: "gradient"
        text: root.ipc.xwayland ? "Xwayland: yes" : "Xwayland: no"
    }

    Detail {
        icon: "keep"
        color: Colors.secondary
        text: root.ipc.pinned ? "Pinned: yes" : "Pinned: no"
    }

    Detail {
        icon: "fullscreen"
        color: Colors.tertiary
        text: {
            const fs = root.ipc.fullscreen;
            if (fs === 0)
                return "Fullscreen state: off";
            if (fs === 1)
                return "Fullscreen state: maximised";
            if (fs !== undefined)
                return "Fullscreen state: on";
            return "Fullscreen state: unknown";
        }
    }

    Item {
        Layout.fillHeight: true
    }

    component Detail: RowLayout {
        id: detail

        required property string icon
        required property string text
        property color color: Colors.on_surface

        Layout.fillWidth: true
        Layout.leftMargin: 20
        Layout.rightMargin: 20
        spacing: 12

        MaterialIcon {
            Layout.alignment: Qt.AlignVCenter
            icon: detail.icon
            size: 20
            color: detail.color
        }

        Text {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            text: detail.text
            elide: Text.ElideRight
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.body
        }
    }
}
