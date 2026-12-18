import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "tokens"
import "../SettingsDefaults.js" as Defaults

// Design token settings: corner radii, spacing, typography and global-only
// motion tokens. Values resolve through SettingsScope: Global edits write
// tokens.json, monitor scope writes that screen's sparse tokens overlay
// (except global-only anim.* tokens, which SettingRow locks).
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    // Page reset only runs in Global scope; the shared header hides it in
    // monitor scope and calls SettingsScope.resetMonitor() for monitor resets.
    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        Config.batchUpdate(() => {
            Config.appearance.fontUi = Defaults.appearance.fontUi;
            Config.appearance.fontMono = Defaults.appearance.fontMono;
            Appearance.resetScreen("");
        });
    }

    StyledRect {
        visible: !SettingsScope.isScreen && Appearance.loadError.length > 0
        Layout.fillWidth: true
        implicitHeight: globalError.implicitHeight + 24
        radius: 16
        color: Colors.error_container

        RowLayout {
            id: globalError
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            anchors.topMargin: 12
            spacing: 12

            MaterialIcon {
                Layout.alignment: Qt.AlignTop
                icon: "warning"
                size: 22
                color: Colors.on_error_container
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                Text {
                    Layout.fillWidth: true
                    text: "tokens.json could not be loaded — changes are not written until the file is fixed"
                    color: Colors.on_error_container
                    font.family: root.screenTokens.fonts.ui
                    font.pixelSize: root.screenTokens.fonts.secondary
                    font.weight: root.screenTokens.fonts.weightMedium
                    wrapMode: Text.WordWrap
                }

                Text {
                    Layout.fillWidth: true
                    text: Appearance.loadError
                    color: Colors.on_error_container
                    font.family: root.screenTokens.fonts.ui
                    font.pixelSize: root.screenTokens.fonts.caption
                    wrapMode: Text.WordWrap
                }

                Text {
                    Layout.fillWidth: true
                    text: "~/.config/isleap-shell/tokens.json"
                    color: Colors.on_error_container
                    opacity: 0.85
                    font.family: root.screenTokens.fonts.mono
                    font.pixelSize: root.screenTokens.fonts.caption
                    elide: Text.ElideMiddle
                }
            }
        }
    }

    RadiiCard {
        Layout.fillWidth: true
    }

    SpacingCard {
        Layout.fillWidth: true
    }

    TypographyCard {
        Layout.fillWidth: true
    }

    MotionTokensCard {
        Layout.fillWidth: true
    }
}
