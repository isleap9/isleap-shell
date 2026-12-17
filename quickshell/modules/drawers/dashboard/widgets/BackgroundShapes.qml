import QtQuick
import qs.components
import qs.config
import qs.services
import "../common"

// Slow drifting Material shapes behind the Media tab (14 shapes, container
// colors at low opacity, sizes 36..124px). They drift and spin only while
// music is playing, like the reference.
Item {
    id: root

    readonly property var shapePool: [
        "Circle", "Cookie4Sided", "Cookie6Sided", "Cookie7Sided", "Cookie9Sided",
        "Cookie12Sided", "Sunny", "VerySunny", "SoftBurst", "Pentagon", "Gem",
        "Arch", "Arrow", "Pill", "Triangle", "Fan", "Oval"
    ]
    readonly property var opacityPool: [0.16, 0.16, 0.04, 0.16]

    property int count: 14
    property real minSize: 36
    property real maxSize: 124
    property real minSpeed: 4
    property real maxSpeed: 18
    property real minRotSpeed: -12
    property real maxRotSpeed: 12
    property real phase: 0
    property bool active: true
    property bool shapesPlaced: false

    clip: true

    function rand(min: real, max: real): real {
        return min + Math.random() * (max - min);
    }

    function initShapes(): void {
        if (root.shapesPlaced || root.width <= 0 || root.height <= 0)
            return;
        const count = shapeRepeater.count;
        if (count === 0)
            return;
        for (let i = 0; i < count; i++) {
            const s = shapeRepeater.itemAt(i);
            if (!s)
                continue;
            s.x = root.rand(0, Math.max(1, root.width - s.width));
            s.y = root.rand(0, Math.max(1, root.height - s.height));
            s.rotation = root.rand(0, 360);
        }
        root.shapesPlaced = true;
    }

    Component.onCompleted: Qt.callLater(root.initShapes)
    onWidthChanged: Qt.callLater(root.initShapes)
    onHeightChanged: Qt.callLater(root.initShapes)

    function signedRand(min: real, max: real): real {
        return root.rand(min, max) * (Math.random() < 0.5 ? -1 : 1);
    }

    function shapeColor(index: int): color {
        switch (index) {
        case 0:
            return Colors.primary_container;
        case 1:
            return Colors.secondary_container;
        case 2:
            return Colors.tertiary_container;
        default:
            return Colors.outline_variant;
        }
    }

    Repeater {
        id: shapeRepeater
        model: root.count

        M3Shape {
            id: shapeItem

            required property int index

            readonly property real baseSize: root.minSize + (shapeItem.index / root.count) * (root.maxSize - root.minSize)
            readonly property int colourIdx: Math.floor(Math.random() * 4)
            property real vx: root.signedRand(root.minSpeed, root.maxSpeed)
            property real vy: root.signedRand(root.minSpeed, root.maxSpeed)
            property real vr: root.rand(root.minRotSpeed, root.maxRotSpeed)

            implicitSize: baseSize
            shape: root.shapePool[Math.floor(Math.random() * root.shapePool.length)]
            color: root.shapeColor(colourIdx)
            opacity: root.opacityPool[colourIdx]

            Component.onCompleted: Qt.callLater(root.initShapes)
        }
    }

    Timer {
        interval: 33
        repeat: true
        running: root.visible && root.active && root.width > 0 && root.height > 0 && Player.playing
        onTriggered: {
            const dt = 0.033;
            const count = shapeRepeater.count;
            for (let i = 0; i < count; i++) {
                const s = shapeRepeater.itemAt(i);
                if (!s)
                    continue;
                s.x += s.vx * dt;
                s.y += s.vy * dt;
                s.rotation += s.vr * dt;
                if (s.x + s.width < 0)
                    s.x = root.width;
                else if (s.x > root.width)
                    s.x = -s.width;
                if (s.y + s.height < 0)
                    s.y = root.height;
                else if (s.y > root.height)
                    s.y = -s.height;
            }
        }
    }
}
