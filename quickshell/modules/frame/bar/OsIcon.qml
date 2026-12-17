import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

Item {
    id: root

    signal clicked

    readonly property string logoPath: {
        let value = String(Config.general.logo ?? "").trim();
        if (value.startsWith("~/"))
            value = Quickshell.env("HOME") + value.slice(1);
        return value;
    }

    implicitWidth: 28
    implicitHeight: 28

    Image {
        anchors.centerIn: parent
        width: 24
        height: 24
        source: root.logoPath.length > 0 ? "file://" + root.logoPath : ""
        sourceSize: Qt.size(48, 48)
        fillMode: Image.PreserveAspectFit
        smooth: true
        visible: root.logoPath.length > 0 && status === Image.Ready
    }

    ArchIcon {
        anchors.centerIn: parent
        visible: root.logoPath.length === 0 && SystemInfo.isArch
        size: 24
        color: Colors.tertiary
    }

    MaterialIcon {
        anchors.centerIn: parent
        visible: root.logoPath.length === 0 && !SystemInfo.isArch
        icon: "computer"
        size: 22
        color: Colors.tertiary
    }

    DashState {
        anchors.fill: parent
        radius: width / 2
        onClicked: root.clicked()
    }
}
