import QtQuick
import QtQuick.Effects
import Quickshell
import qs.components
import qs.config
import qs.services
import qs.modules.frame

// Live miniature preview of the frame and bar. The real Bar component is
// rendered at a reduced scale inside the preview cutout, using the active
// scope's Config values and matching screen so edge, thickness, module
// order/visibility, workspace style and clock format all match the actual bar.
Item {
    id: root

    property string edge: "left"
    signal edgePicked(string value)

    readonly property var cfg: SettingsScope.config
    readonly property var previewScreen: {
        const screens = Quickshell.screens || [];
        if (SettingsScope.screen.length > 0) {
            for (let i = 0; i < screens.length; i++) {
                const candidate = screens[i];
                if (candidate && String(candidate.name) === SettingsScope.screen)
                    return candidate;
            }
        }
        return screens.length > 0 ? screens[0] : null;
    }
    readonly property bool vertical: edge === "left" || edge === "right"
    // 560x320 preview at 0.45 gives a virtual 1244x711 canvas, enough for the
    // full bar with all modules even at the maximum workspace count.
    readonly property real stageScale: 0.45
    readonly property real previewBar: Number(cfg.bar.thickness) * root.stageScale
    readonly property real previewFrame: Number(cfg.appearance.frameThickness) * root.stageScale
    readonly property real previewRadius: Number(cfg.appearance.frameRadius) * root.stageScale
    readonly property string hoveredEdge: hoverArea.edge

    implicitWidth: 560
    implicitHeight: 320
    clip: true

    StyledRect {
        id: frame
        anchors.fill: parent
        radius: 22
        color: Colors.surface
        border.width: 1
        border.color: Colors.outline_variant

        Behavior on color {
            CAnim {}
        }
    }

    Item {
        id: cutout

        readonly property real cornerRadius: Math.min(root.previewRadius, Math.min(width, height) / 2)

        x: root.edge === "left" ? root.previewBar : root.previewFrame
        y: root.edge === "top" ? root.previewBar : root.previewFrame
        width: parent.width - (root.edge === "left" || root.edge === "right" ? root.previewBar : root.previewFrame) - root.previewFrame
        height: parent.height - (root.edge === "top" || root.edge === "bottom" ? root.previewBar : root.previewFrame) - root.previewFrame

        Behavior on x {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
        Behavior on y {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
        Behavior on width {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
        Behavior on height {
            Anim {
                type: Anim.DefaultSpatial
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: cutout.cornerRadius
            color: Colors.surface_container

            Behavior on color {
                CAnim {}
            }
            Behavior on radius {
                Anim {
                    type: Anim.DefaultSpatial
                }
            }
        }

        // User wallpaper as the desktop background inside the cutout, masked
        // to the rounded cutout so its corners match the frame.
        Rectangle {
            id: wallpaperMask

            anchors.fill: parent
            radius: cutout.cornerRadius
            color: "white"
            visible: false
            layer.enabled: true

            Behavior on radius {
                Anim {
                    type: Anim.DefaultSpatial
                }
            }
        }

        Image {
            id: wallpaperImage

            anchors.fill: parent
            visible: false
            source: Wallpaper.previewSource
            sourceSize: Qt.size(1120, 640)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
        }

        MultiEffect {
            anchors.fill: parent
            source: wallpaperImage
            maskEnabled: true
            maskSource: wallpaperMask
            autoPaddingEnabled: false
            opacity: wallpaperImage.status === Image.Ready ? 1 : 0

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        // Soft scrim so the miniature bar and frame stay readable on bright
        // wallpapers without hiding the wallpaper itself.
        Rectangle {
            anchors.fill: parent
            radius: cutout.cornerRadius
            visible: wallpaperImage.status === Image.Ready
            color: Colors.surface
            opacity: 0.12
        }
    }

    // Render the actual Bar at real component sizes, then scale it down so the
    // preview is an exact miniature of the configured bar.
    Item {
        id: barStage

        width: root.width / root.stageScale
        height: root.height / root.stageScale
        scale: root.stageScale
        transformOrigin: Item.TopLeft
        clip: false

        Bar {
            anchors.fill: parent
            screen: root.previewScreen
            edge: root.edge
            thickness: Number(root.cfg.bar.thickness)
            revealBar: true
            enabled: false
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        property string edge: ""

        onPositionChanged: point => {
            const left = point.x < 28;
            const right = point.x > width - 28;
            const top = point.y < 28;
            const bottom = point.y > height - 28;
            if (left) edge = "left";
            else if (right) edge = "right";
            else if (top) edge = "top";
            else if (bottom) edge = "bottom";
            else edge = "";
        }
        onExited: edge = ""
        onClicked: point => {
            const left = point.x < 28;
            const right = point.x > width - 28;
            const top = point.y < 28;
            const bottom = point.y > height - 28;
            if (left) root.edgePicked("left");
            else if (right) root.edgePicked("right");
            else if (top) root.edgePicked("top");
            else if (bottom) root.edgePicked("bottom");
        }
    }
}
