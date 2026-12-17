import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../../services/PopoutHelpers.js" as Helpers

ColumnLayout {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    spacing: 12
    implicitWidth: 400

    readonly property var network: Popouts.passwordNetwork
    property string buffer: ""
    property bool connecting: false
    property bool hasError: false

    function canConnect(): bool {
        return !!(root.network && root.network.ssid && Helpers.canConnectPassword(root.buffer, root.connecting));
    }

    function submit(): void {
        if (!root.canConnect())
            return;
        root.connecting = true;
        root.hasError = false;
        Nmcli.connect(String(root.network.ssid), root.buffer);
    }

    function back(): void {
        root.connecting = false;
        Popouts.backToNetwork();
    }

    function handleEscape(): bool {
        root.back();
        return true;
    }

    Component.onCompleted: Qt.callLater(() => field.forceActiveFocus())

    MaterialIcon {
        Layout.alignment: Qt.AlignHCenter
        icon: "lock"
        size: 48
        color: Colors.on_surface
    }

    Text {
        Layout.alignment: Qt.AlignHCenter
        text: "Enter password"
        color: Colors.on_surface
        font.family: screenTokens.fonts.ui
        font.pixelSize: 16
        font.weight: screenTokens.fonts.weightMedium
    }

    Text {
        Layout.alignment: Qt.AlignHCenter
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: "Network: " + (root.network && root.network.ssid ? root.network.ssid : "Unknown network")
        color: Colors.outline
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
    }

    Text {
        Layout.fillWidth: true
        Layout.topMargin: 4
        visible: root.connecting || root.hasError
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: root.hasError
            ? "Connection failed. Please check your password and try again."
            : (root.connecting ? "Connecting..." : "")
        color: root.hasError ? Colors.error : Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
    }

    FocusScope {
        id: field

        Layout.fillWidth: true
        Layout.topMargin: 8
        implicitHeight: 48
        focus: true
        activeFocusOnTab: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.back();
                event.accepted = true;
                return;
            }
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (root.canConnect())
                    root.submit();
                event.accepted = true;
                return;
            }
            if (event.key === Qt.Key_Tab) {
                event.accepted = false;
                return;
            }
            if (event.key === Qt.Key_Backspace) {
                root.buffer = Helpers.editPassword(root.buffer, {
                    type: "backspace",
                    ctrl: (event.modifiers & Qt.ControlModifier) !== 0
                });
                root.hasError = false;
                event.accepted = true;
                return;
            }
            if (event.text && event.text.length > 0) {
                root.buffer = Helpers.editPassword(root.buffer, { type: "append", text: event.text });
                root.hasError = false;
                event.accepted = true;
            }
        }

        StyledRect {
            anchors.fill: parent
            radius: 16
            color: Colors.surface_container_highest
            border.width: root.hasError ? 3 : (field.activeFocus ? 3 : 1)
            border.color: root.hasError
                ? Colors.error
                : (field.activeFocus ? Colors.primary : Colors.outline)

            Behavior on border.color {
                CAnim {}
            }
            Behavior on border.width {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.buffer.length === 0
            text: "Password"
            color: Colors.outline
            font.family: screenTokens.fonts.mono
            font.pixelSize: screenTokens.fonts.body
        }

        Row {
            anchors.centerIn: parent
            spacing: 4

            Repeater {
                model: root.buffer.split("")

                Rectangle {
                    width: 10
                    height: 10
                    radius: 5
                    color: Colors.on_surface
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: field.forceActiveFocus()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 4
        spacing: 12

        Item {
            Layout.fillWidth: true
            implicitHeight: 40
            opacity: root.connecting ? 0.45 : 1

            StyledRect {
                anchors.fill: parent
                radius: 20
                color: Colors.secondary_container
            }

            Text {
                anchors.centerIn: parent
                text: "Cancel"
                color: Colors.on_secondary_container
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
                font.weight: screenTokens.fonts.weightMedium
            }

            DashState {
                anchors.fill: parent
                radius: 20
                color: Colors.on_secondary_container
                disabled: root.connecting
                onClicked: root.back()
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: 40
            opacity: root.canConnect() ? 1 : 0.45

            StyledRect {
                anchors.fill: parent
                radius: 20
                color: Colors.primary
            }

            Text {
                anchors.centerIn: parent
                text: root.connecting ? "Connecting..." : "Connect"
                color: Colors.on_primary
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
                font.weight: screenTokens.fonts.weightMedium
            }

            DashState {
                anchors.fill: parent
                radius: 20
                color: Colors.on_primary
                disabled: !root.canConnect()
                onClicked: root.submit()
            }
        }
    }

    Connections {
        target: Nmcli

        function onConnectionFailed(ssid: string) {
            if (!root.connecting || !root.network || !root.network.ssid)
                return;
            if (String(ssid).toLowerCase() === String(root.network.ssid).toLowerCase()) {
                root.connecting = false;
                root.hasError = true;
                root.buffer = "";
                Nmcli.forget(ssid);
            }
        }

        function onActiveChanged() {
            if (!root.connecting || !root.network || !root.network.ssid)
                return;
            const activeSsid = Nmcli.active?.ssid ? String(Nmcli.active.ssid).toLowerCase().trim() : "";
            if (activeSsid.length > 0 && activeSsid === String(root.network.ssid).toLowerCase().trim()) {
                root.connecting = false;
                Popouts.backToNetwork();
            }
        }
    }
}
