import QtQuick
import qs.config
import qs.services

// Thin media seek slider matching the reference: rounded remaining track
// (secondaryContainer), primary filled part (wavy while playing), 4px tall
// vertical handle and a small end dot. Emits `released(fraction)` when the
// user finishes a click/drag.
Item {
    id: root

    property real value: 0
    property bool interactive: true
    property bool wavy: false
    property bool animateWave: false
    property real waveFrequency: 5
    property int waveDuration: 2000

    property color fgColour: root.enabled ? Colors.primary : Qt.rgba(Colors.on_surface.r, Colors.on_surface.g, Colors.on_surface.b, 0.38)
    property color bgColour: root.enabled ? Colors.secondary_container : Qt.rgba(Colors.on_surface.r, Colors.on_surface.g, Colors.on_surface.b, 0.1)
    property real radius: 12

    property bool dragging: false
    property real dragValue: 0
    property real animatedValue: 0
    property real waveProgress: 0

    readonly property real current: root.dragging ? root.dragValue : root.animatedValue
    readonly property real handleWidth: 4
    readonly property real handleGap: 4
    readonly property real filledWidth: Math.max(0, (root.width - root.handleWidth - root.handleGap) * root.current)
    readonly property real remainingX: root.filledWidth + root.handleGap + root.handleWidth + root.handleGap
    readonly property real remainingWidth: Math.max(0, root.width - root.remainingX)
    readonly property real remainingOpacity: Math.min(1, root.remainingWidth / 12)

    signal released(real fraction)

    implicitWidth: 200
    implicitHeight: 12
    enabled: root.interactive
    opacity: root.enabled ? 1 : 0.9

    function clamp(v): real {
        const n = Number(v);
        if (!isFinite(n))
            return 0;
        return Math.max(0, Math.min(1, n));
    }

    function syncValue(): void {
        root.animatedValue = root.clamp(root.value);
    }

    onValueChanged: root.syncValue()
    Component.onCompleted: root.syncValue()

    Behavior on animatedValue {
        enabled: !root.dragging
        NumberAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    // Filled part: wavy line while playing, rounded pill otherwise.
    Canvas {
        id: waveCanvas

        visible: root.wavy
        x: 0
        y: (root.height - height) / 2
        width: root.filledWidth
        height: root.height * 2
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const lw = root.height * 0.7;
            const amp = lw * 0.5;
            const centerY = height / 2;
            const fullLength = Math.max(1, root.width - root.handleWidth - root.handleGap);
            const phase = root.waveProgress * 2 * Math.PI;
            ctx.strokeStyle = root.fgColour;
            ctx.lineWidth = lw;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            ctx.beginPath();
            let first = true;
            for (let x = lw / 2; x <= width - lw / 2; x += 1) {
                const theta = root.waveFrequency * 2 * Math.PI * x / fullLength + phase;
                const y = centerY + amp * Math.sin(theta);
                if (first) {
                    ctx.moveTo(x, y);
                    first = false;
                } else {
                    ctx.lineTo(x, y);
                }
            }
            ctx.stroke();
        }
    }

    onWaveProgressChanged: waveCanvas.requestPaint()
    onFgColourChanged: waveCanvas.requestPaint()
    onWidthChanged: waveCanvas.requestPaint()
    onWavyChanged: waveCanvas.requestPaint()

    NumberAnimation on waveProgress {
        running: root.wavy && root.animateWave
        from: 0
        to: 1
        duration: Math.max(1, root.waveDuration)
        loops: Animation.Infinite
        easing.type: Easing.Linear
    }

    Rectangle {
        visible: !root.wavy
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        width: root.filledWidth
        height: root.height
        radius: root.height / 2
        topRightRadius: 2
        bottomRightRadius: 2
        color: root.fgColour
        antialiasing: true

        Behavior on color {
            ColorAnimation { duration: 200 }
        }
    }

    // Remaining track.
    Rectangle {
        visible: root.remainingWidth > 0.5
        x: root.remainingX
        anchors.verticalCenter: parent.verticalCenter
        width: root.remainingWidth
        height: root.height * root.remainingOpacity
        radius: Math.min(root.height / 2, height / 2)
        topLeftRadius: 2
        bottomLeftRadius: 2
        color: root.bgColour
        opacity: root.remainingOpacity
        antialiasing: true
    }

    // End dot.
    Rectangle {
        visible: root.remainingOpacity > 0.02
        anchors.right: parent.right
        anchors.rightMargin: 4 * root.remainingOpacity
        anchors.verticalCenter: parent.verticalCenter
        width: 4 * root.remainingOpacity
        height: width
        radius: width / 2
        color: root.fgColour
    }

    // Handle.
    Rectangle {
        x: root.filledWidth + root.handleGap
        anchors.verticalCenter: parent.verticalCenter
        width: root.handleWidth
        height: root.height * (mouse.pressed ? 3.5 : 3)
        radius: width / 2
        color: root.fgColour
        antialiasing: true

        Behavior on height {
            NumberAnimation {
                duration: 250
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: Math.max(32, root.height * 3)
        enabled: root.enabled
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        property real pressStartX: 0
        property real pressStartPos: 0
        property real dragDelta: 0

        onPressed: event => {
            mouse.pressStartX = event.x;
            mouse.pressStartPos = root.current;
            mouse.dragDelta = 0;
            root.dragging = true;
            root.dragValue = root.clamp(mouse.pressStartPos);
            event.accepted = true;
        }
        onPositionChanged: event => {
            if (!mouse.pressed)
                return;
            mouse.dragDelta = (event.x - mouse.pressStartX) / Math.max(1, width);
            root.dragValue = root.clamp(mouse.pressStartPos + mouse.dragDelta);
        }
        onReleased: event => {
            if (!root.dragging)
                return;
            const clickPos = event.x / Math.max(1, width);
            const finalPos = mouse.dragDelta !== 0 ? root.clamp(mouse.pressStartPos + mouse.dragDelta) : root.clamp(clickPos);
            root.dragValue = finalPos;
            root.dragging = false;
            mouse.dragDelta = 0;
            root.released(finalPos);
        }
        onCanceled: root.dragging = false
    }
}
