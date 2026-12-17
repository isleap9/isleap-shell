import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../common"
import "../common/Units.js" as Units

// Network card matching the reference (390x220, 28px radius): header, a
// borderless two-line sparkline with soft gradient fills (upload secondary
// first, download tertiary in front), and Download / Upload / Total rows.
StyledRect {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    radius: 28
    color: Colors.surface_container
    implicitWidth: 390
    implicitHeight: 220

    property real smoothMax: 1024
    property real slideProgress: 0
    property real targetMax: 1024

    onTargetMaxChanged: slideRestart.restart()

    Behavior on smoothMax {
        Anim {
            type: Anim.DefaultSpatial
        }
    }

    Connections {
        target: NetworkUsage

        function onDownloadHistoryChanged() {
            root.updateTargetMax();
        }
        function onUploadHistoryChanged() {
            root.updateTargetMax();
        }
    }

    function updateTargetMax(): void {
        const down = NetworkUsage.downloadHistory ?? [];
        const up = NetworkUsage.uploadHistory ?? [];
        let peak = 1024;
        for (const v of down)
            peak = Math.max(peak, Number(v) || 0);
        for (const v of up)
            peak = Math.max(peak, Number(v) || 0);
        root.targetMax = peak;
        root.smoothMax = peak;
    }

    function formatRate(bytes): string {
        return Units.formatBytes(bytes, true);
    }

    function formatTotalRate(down, up): string {
        return "↓" + Units.formatBytes(down, false) + " ↑" + Units.formatBytes(up, false);
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: 16
        anchors.bottomMargin: 12
        spacing: 0

        RowLayout {
            spacing: 8

            DIcon {
                icon: "swap_vert"
                size: 18
                color: Colors.primary
            }

            DText {
                text: "Network"
                size: 16
                weight: Font.Medium
                color: Colors.on_surface
            }
        }

        Item {
            Layout.topMargin: 12
            Layout.bottomMargin: 8
            Layout.fillWidth: true
            Layout.fillHeight: true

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
                    const historyLength = Math.max(2, NetworkUsage.maxSamples);
                    const maxValue = Math.max(1, root.smoothMax);
                    const stepX = w / (historyLength - 1);

                    function drawLine(data, color, fillAlpha): void {
                        if (!data || data.length < 2)
                            return;
                        const startX = w - (data.length - 1) * stepX - stepX * root.slideProgress + stepX;
                        ctx.beginPath();
                        for (let i = 0; i < data.length; i++) {
                            const x = startX + i * stepX;
                            const y = h - ((Number(data[i]) || 0) / maxValue) * h;
                            if (i === 0)
                                ctx.moveTo(x, y);
                            else
                                ctx.lineTo(x, y);
                        }
                        ctx.strokeStyle = color;
                        ctx.lineWidth = 2;
                        ctx.lineCap = "round";
                        ctx.lineJoin = "round";
                        ctx.stroke();

                        const lastX = startX + (data.length - 1) * stepX;
                        ctx.lineTo(lastX, h);
                        ctx.lineTo(startX, h);
                        ctx.closePath();
                        ctx.globalAlpha = fillAlpha;
                        ctx.fillStyle = color;
                        ctx.fill();
                        ctx.globalAlpha = 1;
                    }

                    drawLine(up, Colors.secondary, 0.15);
                    drawLine(down, Colors.tertiary, 0.2);
                }
            }

            DText {
                anchors.centerIn: parent
                visible: (NetworkUsage.downloadHistory ?? []).length < 2
                text: "Collecting data..."
                size: 12
                color: Colors.outline
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            DIcon {
                icon: "download"
                size: 18
                color: Colors.tertiary
            }

            DText {
                text: "Download"
                size: 12
                color: Colors.on_surface_variant
            }

            Item { Layout.fillWidth: true }

            DText {
                text: root.formatRate(NetworkUsage.downloadSpeed)
                size: 12
                weight: Font.Medium
                color: Colors.tertiary
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            DIcon {
                icon: "upload"
                size: 18
                color: Colors.secondary
            }

            DText {
                text: "Upload"
                size: 12
                color: Colors.on_surface_variant
            }

            Item { Layout.fillWidth: true }

            DText {
                text: root.formatRate(NetworkUsage.uploadSpeed)
                size: 12
                weight: Font.Medium
                color: Colors.secondary
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            DIcon {
                icon: "history"
                size: 18
                color: Colors.on_surface_variant
            }

            DText {
                text: "Total"
                size: 12
                color: Colors.on_surface_variant
            }

            Item { Layout.fillWidth: true }

            DText {
                text: root.formatTotalRate(NetworkUsage.downloadTotal, NetworkUsage.uploadTotal)
                size: 12
                color: Colors.on_surface_variant
            }
        }
    }

    NumberAnimation {
        id: slideRestart
        target: root
        property: "slideProgress"
        from: 0
        to: 1
        duration: Math.max(250, screenCfg.dashboard.resources.intervalMs || 2000)
        easing.type: Easing.Linear
    }

    Connections {
        target: NetworkUsage
        function onDownloadHistoryChanged() { graph.requestPaint(); }
        function onUploadHistoryChanged() { graph.requestPaint(); }
        function onMaxSamplesChanged() { graph.requestPaint(); }
    }

    Connections {
        target: root
        function onSmoothMaxChanged() { graph.requestPaint(); }
        function onSlideProgressChanged() { graph.requestPaint(); }
    }

    Connections {
        target: Colors
        function onTertiaryChanged() { graph.requestPaint(); }
        function onSecondaryChanged() { graph.requestPaint(); }
    }
}
