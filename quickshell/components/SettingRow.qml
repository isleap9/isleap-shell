import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.config
import qs.services
import qs.modules.settings

// Label + description on the left, a control on the right. Children declared
// inside a SettingRow are placed in the control slot. Optional scope props
// mark a row as editing the active scope's config/token value.
Item {
    id: root


    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property string label: ""
    property string description: ""
    property string icon: ""
    property string scopePath: ""
    property string scopeKind: "config"
    readonly property bool scopeManaged: root.scopePath.length > 0
    readonly property bool scopeLocked: root.scopePath.length > 0 && SettingsScope.isScreen && SettingsScope.isGlobalOnly(root.scopeKind, root.scopePath)
    readonly property bool scopeOverridden: root.scopePath.length > 0 && SettingsScope.isOverridden(root.scopeKind, root.scopePath)
    readonly property bool scopeBlocked: root.scopeManaged && (root.scopeLocked || SettingsScope.readOnly)
    default property alias control: controlLayout.data

    implicitWidth: 360
    implicitHeight: row.implicitHeight
    enabled: !root.scopeBlocked
    opacity: enabled && !root.scopeBlocked ? 1 : 0.45

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    RowLayout {
        id: row
        width: parent.width
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        StyledRect {
            visible: root.icon.length > 0
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            Layout.alignment: Qt.AlignVCenter
            radius: 18
            color: Colors.surface_container_highest

            MaterialIcon {
                anchors.centerIn: parent
                icon: root.icon
                size: 20
                color: Colors.on_surface_variant
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: root.label
                color: Colors.on_surface
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.body
                font.weight: screenTokens.fonts.weightRegular
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: root.description.length > 0
                text: root.description
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: screenTokens.fonts.caption
                wrapMode: Text.WordWrap
            }
        }

        RowLayout {
            id: controlLayout
            Layout.alignment: Qt.AlignVCenter
            enabled: !root.scopeBlocked
            spacing: 8

            ScopeOverrideBadge {
                visible: root.scopeOverridden
                Layout.alignment: Qt.AlignVCenter
                scopeKind: root.scopeKind
                scopePath: root.scopePath
            }

            StyledRect {
                id: lockedBadge

                visible: root.scopeManaged && root.scopeLocked
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: lockedContent.implicitWidth + 20
                implicitHeight: 28
                radius: height / 2
                color: Colors.surface_container_highest

                RowLayout {
                    id: lockedContent
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialIcon {
                        icon: "lock"
                        size: 14
                        color: Colors.on_surface_variant
                    }

                    Text {
                        text: "Global only"
                        color: Colors.on_surface_variant
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.caption
                        font.weight: screenTokens.fonts.weightMedium
                    }
                }
            }
        }
    }
}
