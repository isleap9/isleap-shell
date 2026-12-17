pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import "../../services/WallpaperOwnership.js" as WallpaperOwnership

// Per-screen in-shell wallpaper layer. Active when the screen's effective
// background and wallpaper gates are on; the legacy awww/video window owns
// the fallback when either gate is off.
PanelWindow {
    id: root

    required property ShellScreen modelData

    readonly property string windowScreenName: root.modelData ? String(root.modelData.name ?? "") : ""
    readonly property var screenCfg: Config.forScreen(root.windowScreenName)
    readonly property bool inShellActive: WallpaperOwnership.inShellActive(root.screenCfg.background)
    readonly property string wallpaper: Wallpaper.wallpaper || ""
    readonly property string sourceUrl: root.wallpaper.length > 0 ? Wallpaper.sourceUrl : ""
    readonly property string mediaKind: WallpaperOwnership.mediaKind(root.wallpaper)

    screen: modelData
    color: "black"
    visible: root.inShellActive && root.wallpaper.length > 0
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "isleap-wallpaper"
    mask: Region {}

    Loader {
        anchors.fill: parent
        active: root.visible
        sourceComponent: canvasComponent
    }

    Component {
        id: canvasComponent

        WallpaperCanvas {
            anchors.fill: parent
            source: root.sourceUrl
            kind: root.mediaKind
            playing: WallpaperPlayback.playing
            transition: root.screenCfg.background.wallpaperTransition
        }
    }
}
