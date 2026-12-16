import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Network section: Wi-Fi toggle, available networks and inline password entry
// for secured networks that have not been saved yet.
ColumnLayout {
    id: root

    property var pendingNetwork: null
    property string pendingPassword: ""

    spacing: 12

    readonly property int visibleRows: Math.min(Network.wifiNetworks.length, 5)
    readonly property real listHeight: visibleRows > 0
        ? visibleRows * 52 + (visibleRows - 1) * 6
        : 0

    Component.onCompleted: {
        if (Network.wifiEnabled)
            Network.requestScan();
    }

    Tile {
        Layout.fillWidth: true
        Layout.preferredHeight: 64
        checked: Network.wifiEnabled
        icon: Network.wifiEnabled ? "wifi" : "wifi_off"
        label: "Wi-Fi"
        subtitle: {
            if (Network.wiredConnected)
                return "Wired connection active";
            if (!Network.wifiEnabled)
                return "Off";
            return Network.wifiConnected ? Network.activeName : "Not connected";
        }
        interactive: Network.wifiHardwareEnabled
        onToggled: Network.toggleWifi()
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 2

        Text {
            Layout.fillWidth: true
            text: "Networks"
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.caption
            font.weight: Font.Medium
        }

        Text {
            visible: Network.wifiEnabled
            text: root.visibleRows > 0 ? Network.wifiNetworks.length + " found" : ""
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.caption
        }
    }

    ListView {
        id: networkList

        Layout.fillWidth: true
        Layout.preferredHeight: root.listHeight
        visible: Network.wifiEnabled && root.listHeight > 0
        spacing: 6
        clip: true
        model: Network.wifiNetworks
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        delegate: PopupRow {
            id: networkRow

            required property var modelData

            width: networkList.width
            height: 52
            icon: "wifi"
            title: networkRow.modelData.name
            subtitle: {
                if (networkRow.modelData.connected)
                    return "Connected";
                if (networkRow.modelData.known)
                    return "Saved";
                return Network.needsPassword(networkRow.modelData) ? "Secured" : "Open";
            }
            selected: networkRow.modelData.connected
            trailingIcon: networkRow.modelData.connected
                ? "check"
                : (Network.needsPassword(networkRow.modelData) && !networkRow.modelData.known ? "lock" : "")
            onClicked: root.handleNetwork(networkRow.modelData)
        }
    }

    Text {
        Layout.fillWidth: true
        visible: !Network.wifiEnabled
        text: "Wi-Fi is turned off."
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.secondary
    }

    Text {
        Layout.fillWidth: true
        visible: Network.wifiEnabled && Network.wifiNetworks.length === 0
        text: "No networks found"
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.secondary
    }

    StyledRect {
        id: passwordCard

        Layout.fillWidth: true
        Layout.preferredHeight: passwordColumn.implicitHeight + 24
        visible: root.pendingNetwork !== null
        radius: Appearance.radii.medium
        color: Colors.surface_container_high

        ColumnLayout {
            id: passwordColumn

            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: root.pendingNetwork ? "Password for " + root.pendingNetwork.name : ""
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.secondary
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                StyledRect {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 20
                    color: Colors.surface_container_highest

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        visible: passwordInput.text.length === 0
                        text: "Password"
                        color: Colors.on_surface_variant
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.secondary
                    }

                    TextInput {
                        id: passwordInput

                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        selectByMouse: true
                        color: Colors.on_surface
                        selectionColor: Colors.primary
                        selectedTextColor: Colors.on_primary
                        font.family: Appearance.fonts.ui
                        font.pixelSize: Appearance.fonts.body
                        onTextChanged: root.pendingPassword = text
                        onAccepted: root.submitPassword()
                    }
                }

                IconButton {
                    diameter: 40
                    iconSize: 20
                    icon: "check"
                    background: Colors.primary
                    foreground: Colors.on_primary
                    enabled: root.pendingPassword.length > 0
                    onClicked: root.submitPassword()
                }

                IconButton {
                    diameter: 40
                    iconSize: 20
                    icon: "close"
                    background: Colors.surface_container_highest
                    foreground: Colors.on_surface_variant
                    onClicked: root.cancelPassword()
                }
            }
        }
    }

    function handleNetwork(network): void {
        if (!network)
            return;
        if (network.connected || network.known || !Network.needsPassword(network)) {
            Network.connectNetwork(network);
            return;
        }
        root.pendingNetwork = network;
        root.pendingPassword = "";
        passwordInput.text = "";
        Qt.callLater(() => passwordInput.forceActiveFocus());
    }

    function submitPassword(): void {
        if (!root.pendingNetwork || root.pendingPassword.length === 0)
            return;
        Network.connectWithPassword(root.pendingNetwork, root.pendingPassword);
        root.cancelPassword();
    }

    function cancelPassword(): void {
        root.pendingNetwork = null;
        root.pendingPassword = "";
        passwordInput.text = "";
    }
}
