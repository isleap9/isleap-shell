import QtQuick
import qs.components
import qs.config
import qs.services

// Cover art surrounded by a ring of animated radial bars. The animation is a
// lightweight decorative visualiser driven by a phase timer while playing;
// it is not audio-reactive (no cava/audio capture dependency).
Item {
    id: root

    readonly property bool playing: Player.playing
    readonly property bool hasArt: Player.artUrl.length > 0 && coverImage.status === Image.Ready
    readonly property real coverSize: 176
    property real phase: 0

    implicitWidth: 300
    implicitHeight: 348

    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const cx = width / 2;
            const cy = height / 2;
            const count = 64;
            const inner = root.coverSize / 2 + 16;
            const maxLen = Math.max(6, Math.min(width, height) / 2 - inner - 4);

            ctx.lineCap = "round";
            ctx.lineWidth = 3;
            for (let i = 0; i < count; i++) {
                const angle = (i / count) * Math.PI * 2 - Math.PI / 2;
                let amp;
                if (root.playing) {
                    amp = 0.16
                        + 0.4 * Math.abs(Math.sin(root.phase * 1.4 + i * 0.55) * Math.cos(root.phase * 0.7 + i * 0.21))
                        + 0.24 * Math.abs(Math.sin(root.phase * 2.3 + i * 1.3));
                    amp = Math.min(1, amp);
                } else {
                    amp = 0.1 + 0.05 * Math.abs(Math.sin(i * 0.7));
                }
                const outer = inner + maxLen * amp;
                ctx.strokeStyle = Colors.primary;
                ctx.globalAlpha = 0.22 + amp * 0.55;
                ctx.beginPath();
                ctx.moveTo(cx + Math.cos(angle) * inner, cy + Math.sin(angle) * inner);
                ctx.lineTo(cx + Math.cos(angle) * outer, cy + Math.sin(angle) * outer);
                ctx.stroke();
            }
            ctx.globalAlpha = 1;
        }
    }

    Timer {
        interval: 33
        repeat: true
        running: root.playing
        onTriggered: {
            root.phase += 0.055;
            canvas.requestPaint();
        }
    }

    Item {
        anchors.centerIn: parent
        width: root.coverSize
        height: root.coverSize

        StyledRect {
            anchors.fill: parent
            radius: 28
            color: Colors.surface_container_high
            visible: !root.hasArt

            MaterialIcon {
                anchors.centerIn: parent
                icon: "music_note"
                size: 64
                color: Colors.on_surface_variant
            }
        }

        RoundedImage {
            id: coverImage
            anchors.fill: parent
            visible: root.hasArt
            radius: 28
            source: Player.artUrl
            sourceSize: Qt.size(512, 512)
        }
    }

    Connections {
        target: Player
        function onPlayingChanged() { canvas.requestPaint(); }
        function onArtUrlChanged() { canvas.requestPaint(); }
    }

    Connections {
        target: Colors
        function onPrimaryChanged() { canvas.requestPaint(); }
    }
}
