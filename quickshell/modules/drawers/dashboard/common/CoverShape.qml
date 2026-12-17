import QtQuick
import QtQuick.Effects
import qs.components
import qs.config
import qs.services

// Square cover artwork masked by a Material shape that slowly rotates while
// playing (cookie shapes in the media cards). Falls back to an art_track icon
// on a surfaceContainerHighest shape when no artwork is available.
Item {
    id: root

    property string shape: "Cookie12Sided"
    property url source: ""
    property bool playing: Player.playing
    property bool rotateWhenPlaying: true
    property int rotateDuration: 23500
    property real iconScale: 0.35
    property color fallbackColor: Colors.surface_container_highest
    property color iconColor: Colors.on_surface_variant
    property real rotationAngle: 0

    readonly property bool hasArt: String(root.source).length > 0 && image.status === Image.Ready

    implicitWidth: 132
    implicitHeight: 132

    Behavior on fallbackColor {
        CAnim {}
    }

    NumberAnimation on rotationAngle {
        running: true
        paused: !(root.rotateWhenPlaying && root.playing && root.visible)
        from: 360
        to: 0
        duration: root.rotateDuration
        loops: Animation.Infinite
        easing.type: Easing.Linear
    }

    M3Shape {
        anchors.fill: parent
        visible: !root.hasArt
        shape: root.shape
        color: root.fallbackColor
        rotation: root.rotationAngle
    }

    DIcon {
        anchors.centerIn: parent
        visible: !root.hasArt
        icon: image.status === Image.Error ? "broken_image" : "art_track"
        grade: 200
        size: Math.max(1, root.width * root.iconScale)
        color: root.iconColor

    }

    Item {
        id: maskLayer

        anchors.fill: parent
        visible: false
        layer.enabled: true

        M3Shape {
            anchors.fill: parent
            shape: root.shape
            color: "white"
            rotation: root.rotationAngle
        }
    }

    Image {
        id: image

        anchors.fill: parent
        visible: false
        source: root.source
        asynchronous: true
        cache: false
        smooth: true
        sourceSize: Qt.size(Math.max(1, Math.ceil(root.width * 2)), Math.max(1, Math.ceil(root.height * 2)))
        fillMode: Image.PreserveAspectCrop
    }

    MultiEffect {
        anchors.fill: parent
        opacity: root.hasArt ? 1 : 0
        visible: opacity > 0.001
        source: image
        maskEnabled: true
        maskSource: maskLayer
        autoPaddingEnabled: false

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }
}
