import QtQuick
import qs.config
import qs.services

// Compact 60-second load history graph drawn on a Canvas.
Item {
    id: root

    property var cpuData: []
    property var gpuData: []
    property bool showGpu: true
    property int maxSamples: 30
    property color cpuColor: Colors.primary
    property color gpuColor: Colors.tertiary
    property color gridColor: Colors.outline_variant

    implicitHeight: 44

    onCpuDataChanged: canvas.requestPaint()
    onGpuDataChanged: canvas.requestPaint()
    onShowGpuChanged: canvas.requestPaint()
    onMaxSamplesChanged: canvas.requestPaint()
    onCpuColorChanged: canvas.requestPaint()
    onGpuColorChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const pad = 2;
            const h = height - pad * 2;
            const w = width;
            if (w <= 0 || h <= 0)
                return;

            ctx.strokeStyle = root.gridColor;
            ctx.globalAlpha = 0.35;
            ctx.lineWidth = 1;
            ctx.beginPath();
            ctx.moveTo(0, pad + h);
            ctx.lineTo(w, pad + h);
            ctx.stroke();
            ctx.globalAlpha = 1;

            const samples = Math.max(2, root.maxSamples);
            const step = w / (samples - 1);

            function drawSeries(data, color) {
                if (!data || data.length < 2)
                    return;
                ctx.strokeStyle = color;
                ctx.lineWidth = 2;
                ctx.lineJoin = "round";
                ctx.lineCap = "round";
                ctx.beginPath();
                const offset = samples - data.length;
                for (let i = 0; i < data.length; i++) {
                    const x = Math.max(0, Math.min(w, (offset + i) * step));
                    const value = Math.max(0, Math.min(100, Number(data[i]) || 0));
                    const y = pad + h - (value / 100) * h;
                    if (i === 0)
                        ctx.moveTo(x, y);
                    else
                        ctx.lineTo(x, y);
                }
                ctx.stroke();
            }

            drawSeries(root.cpuData, root.cpuColor);
            if (root.showGpu)
                drawSeries(root.gpuData, root.gpuColor);
        }
    }
}
