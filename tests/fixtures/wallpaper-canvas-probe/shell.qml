import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "modules/background"

// Minimal headless probe used by tests/wallpaper-canvas-smoke.sh to verify
// WallpaperCanvas state transitions without opening layer-shell windows.
ShellRoot {
    Item {
        width: 320
        height: 180

        WallpaperCanvas {
            id: canvas

            anchors.fill: parent
            source: ""
            kind: "image"
            transition: "crossfade"
        }
    }

    IpcHandler {
        target: "probe"

        function setScale(value: string): void {
            Config.appearance.animScale = Number(value);
        }

        function setCanvas(src: string, kind: string, transition: string, play: bool): void {
            canvas.playing = play;
            canvas.transition = transition;
            canvas.kind = kind;
            canvas.source = src;
        }

        function state(): string {
            const sources = [];
            const details = [];
            for (let i = 0; i < canvas.children.length; i++) {
                const reveal = canvas.children[i];
                if (!reveal || !reveal.children || reveal.children.length === 0)
                    continue;
                const slot = reveal.children[0];
                if (slot && typeof slot.source === "string") {
                    sources.push(slot.source);
                    details.push({
                        source: slot.source,
                        ready: slot.ready,
                        failed: slot.failed,
                        exists: slot._exists,
                        checked: slot._checked,
                        checking: slot._checking,
                        checkedPath: slot._checkedPath,
                        localPath: slot.localPath
                    });
                }
            }
            return JSON.stringify({
                source: canvas.source,
                currentSource: canvas._currentSource,
                currentKind: canvas._currentKind,
                hasCurrent: canvas._hasCurrent,
                transitioning: canvas._transitioning,
                waiting: canvas._waitingIncoming,
                progress: canvas.progress,
                slots: sources,
                details: details,
                nonEmpty: sources.filter(source => source.length > 0)
            });
        }
    }
}
