import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Network card on the Performance tab: upload/download graph, current speeds
// and session totals from NetworkUsage.
StyledRect {
    id: root

    radius: 22
    color: Colors.surface_container

    function formatSpeed(bytesPerSecond): string {
        const value = Math.max(0, Number(bytesPerSecond) || 0);
        if (value < 1024)
            return Math.round(value) + " B/s";
        if (value < 1048576)
            return (value / 1024).toFixed(value < 10240 ? 1 : 0) + " KB/s";
        if (value < 1073741824)
            return (value / 1048576).toFixed(value < 10485760 ? 1 : 0) + " MB/s";
        return (value / 1073741824).toFixed(1) + " GB/s";
    }

    function formatTotal(bytes): string {
        const value = Math.max(0, Number(bytes) || 0);
        if (value < 1024)
            return Math.round(value) + " B";
        if (value < 1048576)
            return (value / 1024).toFixed(0) + " KB";
        if (value < 1073741824)
            return (value / 1048576).toFixed(1) + " MB";
        return (value / 1073741824).toFixed(2) + " GB";
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 3

        RowLayout {
            spacing: 6

            MaterialIcon {
                icon: "swap_vert"
                size: 18
                color: Colors.primary
            }

            Text {
                text: "Network"
                color: Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: 14
                font.weight: Appearance.fonts.weightMedium
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 54
            Layout.topMargin: 2

            Canvas {
                id: graph
                anchors.fill: parent
                antialiasing: true
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    const w = width;
                    const h = height;
                    if (w <= 0 || h <= 0)
                        return;

                    const down = NetworkUsage.downloadHistory ?? [];
                    const up = NetworkUsage.uploadHistory ?? [];
                    const samples = Math.max(2, NetworkUsage.maxSamples);
                    let peak = 1024;
                    for (const value of down)
                        peak = Math.max(peak, Number(value) || 0);
                    for (const value of up)
                        peak = Math.max(peak, Number(value) || 0);
                    const maxValue = peak * 1.15;

                    ctx.strokeStyle = Colors.outline_variant;
                    ctx.globalAlpha = 0.35;
                    ctx.lineWidth = 1;
                    ctx.beginPath();
                    ctx.moveTo(0, h - 0.5);
                    ctx.lineTo(w, h - 0.5);
                    ctx.moveTo(0, 0.5);
                    ctx.lineTo(w, 0.5);
                    ctx.stroke();
                    ctx.globalAlpha = 1;

                    function drawSeries(data, color, fillAlpha): void {
                        if (!data || data.length < 2)
                            return;
                        const step = w / (samples - 1);
                        const offset = samples - data.length;
                        ctx.beginPath();
                        for (let i = 0; i < data.length; i++) {
                            const x = Math.max(0, Math.min(w, (offset + i) * step));
                            const clamped = Math.max(0, Math.min(maxValue, Number(data[i]) || 0));
                            const y = h - (clamped / maxValue) * (h - 2) - 1;
                            if (i === 0)
                                ctx.moveTo(x, y);
                            else
                                ctx.lineTo(x, y);
                        }
                        ctx.strokeStyle = color;
                        ctx.lineWidth = 2;
                        ctx.lineJoin = "round";
                        ctx.lineCap = "round";
                        ctx.stroke();

                        ctx.lineTo(Math.min(w, (offset + data.length - 1) * step), h);
                        ctx.lineTo(Math.max(0, offset * step), h);
                        ctx.closePath();
                        ctx.globalAlpha = fillAlpha;
                        ctx.fillStyle = color;
                        ctx.fill();
                        ctx.globalAlpha = 1;
                    }

                    drawSeries(down, Colors.tertiary, 0.18);
                    drawSeries(up, Colors.secondary, 0.14);
                }
            }

            Text {
                anchors.centerIn: parent
                visible: (NetworkUsage.downloadHistory ?? []).length < 2
                text: "Collecting data…"
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: 11
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            MaterialIcon {
                icon: "download"
                size: 15
                color: Colors.tertiary
            }

            Text {
                text: "Download"
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: 11
            }

            Item { Layout.fillWidth: true }

            Text {
                text: root.formatSpeed(NetworkUsage.downloadSpeed)
                color: Colors.tertiary
                font.family: Appearance.fonts.ui
                font.pixelSize: 12
                font.weight: Appearance.fonts.weightMedium
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            MaterialIcon {
                icon: "upload"
                size: 15
                color: Colors.secondary
            }

            Text {
                text: "Upload"
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: 11
            }

            Item { Layout.fillWidth: true }

            Text {
                text: root.formatSpeed(NetworkUsage.uploadSpeed)
                color: Colors.secondary
                font.family: Appearance.fonts.ui
                font.pixelSize: 12
                font.weight: Appearance.fonts.weightMedium
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            MaterialIcon {
                icon: "history"
                size: 14
                color: Colors.on_surface_variant
            }

            Text {
                text: "Total"
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: 11
            }

            Item { Layout.fillWidth: true }

            Text {
                text: "↓" + root.formatTotal(NetworkUsage.downloadTotal) + " ↑" + root.formatTotal(NetworkUsage.uploadTotal)
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: 11
            }
        }
    }

    Connections {
        target: NetworkUsage
        function onDownloadHistoryChanged() { graph.requestPaint(); }
        function onUploadHistoryChanged() { graph.requestPaint(); }
        function onMaxSamplesChanged() { graph.requestPaint(); }
    }

    onWidthChanged: graph.requestPaint()
    onHeightChanged: graph.requestPaint()

    Connections {
        target: Colors
        function onPrimaryChanged() { graph.requestPaint(); }
        function onSecondaryChanged() { graph.requestPaint(); }
        function onTertiaryChanged() { graph.requestPaint(); }
        function onOutlineVariantChanged() { graph.requestPaint(); }
    }
}
