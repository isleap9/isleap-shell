import QtQuick
import qs.config
import "../../services/WallpaperOwnership.js" as WallpaperOwnership
import "../../services/WallpaperTransition.js" as WallpaperTransition
// Double-buffered wallpaper renderer with cheap pure-QML transitions. The
// outgoing slot stays visible while the incoming slot loads; source changes
// during a transition commit the incoming visual first (latest wins).
Item {
    id: root
    property string source: ""
    property string kind: WallpaperOwnership.mediaKind(root.source)
    property bool playing: true
    property string transition: "crossfade"
    readonly property string normalizedTransition: WallpaperTransition.normalize(root.transition)
    readonly property bool transitioning: root._transitioning
    property bool _transitioning: false
    property real progress: 1
    property bool _hasCurrent: false
    property bool _currentIsA: true
    property bool _incomingIsA: false
    property bool _waitingIncoming: false
    property bool _applyQueued: false
    property string _currentSource: ""
    property string _currentKind: ""
    property string _incomingSource: ""
    property string _incomingKind: ""
    function _slot(isA): var {
        return isA ? slotA : slotB;
    }
    function _reveal(isA): var {
        return isA ? revealA : revealB;
    }
    function _resetReveal(isA): void {
        const reveal = root._reveal(isA);
        reveal.x = 0;
        reveal.y = 0;
        reveal.width = root.width;
        reveal.height = root.height;
    }
    function _clearSlot(isA): void {
        const slot = root._slot(isA);
        slot.source = "";
        const reveal = root._reveal(isA);
        reveal.visible = false;
        reveal.opacity = 0;
        slot.scale = 1;
        root._resetReveal(isA);
    }
    function _scheduleApply(): void {
        if (root._applyQueued)
            return;
        root._applyQueued = true;
        Qt.callLater(function() {
            root._applyQueued = false;
            root.applySource();
        });
    }
    function _commitIncoming(stopAnimation): void {
        if (root._waitingIncoming) {
            root._waitingIncoming = false;
            root._clearSlot(root._incomingIsA);
            return;
        }
        if (!root._transitioning)
            return;
        if (stopAnimation)
            progressAnim.stop();
        const incoming = root._incomingIsA;
        const outgoing = root._currentIsA;
        root._currentIsA = incoming;
        root._currentSource = root._incomingSource;
        root._currentKind = root._incomingKind;
        root._hasCurrent = true;
        root._transitioning = false;
        root.progress = 1;
        root._resetReveal(incoming);
        root._reveal(incoming).visible = true;
        root._reveal(incoming).opacity = 1;
        root._slot(incoming).scale = 1;
        root._clearSlot(outgoing);
    }
    function _maybeStartIncoming(): void {
        if (!root._waitingIncoming)
            return;
        const isA = root._incomingIsA;
        const slot = root._slot(isA);
        if (slot.failed) {
            root._waitingIncoming = false;
            root._clearSlot(isA);
            return;
        }
        if (!slot.ready || slot.source !== root._incomingSource)
            return;
        root._waitingIncoming = false;
        root._transitioning = true;
        const reveal = root._reveal(isA);
        reveal.visible = true;
        root.progress = 0;
        root._applyProgress(0);
        const duration = Number(Appearance.anim.large);
        if (!isFinite(duration) || duration <= 0) {
            root._applyProgress(1);
            root._finishTransition();
            return;
        }
        progressAnim.restart();
    }
    function _abortIfIncomingFailed(): void {
        if (!root._transitioning || !root._slot(root._incomingIsA).failed)
            return;
        progressAnim.stop();
        root._transitioning = false;
        root.progress = 1;
        root._clearSlot(root._incomingIsA);
        const current = root._currentIsA;
        root._resetReveal(current);
        const reveal = root._reveal(current);
        reveal.visible = true;
        reveal.opacity = 1;
        root._slot(current).scale = 1;
    }
    function _onSlotStateChanged(): void {
        if (root._waitingIncoming) {
            Qt.callLater(root._maybeStartIncoming);
            return;
        }
        if (root._transitioning)
            Qt.callLater(root._abortIfIncomingFailed);
    }
    function applySource(): void {
        const nextSource = root.source.length > 0 ? root.source : "";
        const nextKind = WallpaperOwnership.mediaKind(nextSource) || root.kind;
        if (root._transitioning && root._slot(root._incomingIsA).failed)
            root._abortIfIncomingFailed();
        else if (root._transitioning || root._waitingIncoming)
            root._commitIncoming(true);
        if (nextSource.length === 0) {
            progressAnim.stop();
            root._clearSlot(true);
            root._clearSlot(false);
            root._hasCurrent = false;
            root._currentSource = "";
            root._currentKind = "";
            root._transitioning = false;
            root._waitingIncoming = false;
            root.progress = 1;
            return;
        }
        if (!root._hasCurrent) {
            const current = root._currentIsA;
            root._clearSlot(!current);
            root._resetReveal(current);
            const slot = root._slot(current);
            slot.kind = nextKind;
            slot.source = nextSource;
            const reveal = root._reveal(current);
            reveal.visible = true;
            reveal.opacity = 1;
            slot.scale = 1;
            root._currentSource = nextSource;
            root._currentKind = nextKind;
            root._hasCurrent = true;
            root._transitioning = false;
            root._waitingIncoming = false;
            root.progress = 1;
            return;
        }
        if (nextSource === root._currentSource && nextKind === root._currentKind)
            return;
        const incoming = !root._currentIsA;
        root._incomingIsA = incoming;
        root._incomingSource = nextSource;
        root._incomingKind = nextKind;
        root._waitingIncoming = true;
        root._resetReveal(incoming);
        const reveal = root._reveal(incoming);
        reveal.visible = false;
        reveal.opacity = 0;
        const slot = root._slot(incoming);
        slot.kind = nextKind;
        slot.source = nextSource;
        slot.scale = 1;
        Qt.callLater(root._maybeStartIncoming);
    }
    function _applyProgress(p): void {
        if (!root._hasCurrent)
            return;
        const state = WallpaperTransition.visualState(root.normalizedTransition, p);
        const current = root._currentIsA;
        const incoming = root._incomingIsA;
        const currentReveal = root._reveal(current);
        const incomingReveal = root._reveal(incoming);
        root._resetReveal(current);
        root._resetReveal(incoming);
        currentReveal.visible = true;
        incomingReveal.visible = true;
        currentReveal.opacity = state.currentOpacity;
        incomingReveal.opacity = state.incomingOpacity;
        root._slot(current).scale = 1;
        root._slot(incoming).scale = state.incomingScale;
        incomingReveal.x = state.x * root.width;
        incomingReveal.y = state.y * root.height;
        incomingReveal.width = state.width * root.width;
        incomingReveal.height = state.height * root.height;
    }
    function _finishTransition(): void {
        if (root._transitioning && root._slot(root._incomingIsA).failed) {
            root._abortIfIncomingFailed();
            return;
        }
        root._commitIncoming(false);
    }
    function _refreshGeometry(): void {
        if (root._transitioning) {
            root._applyProgress(root.progress);
            return;
        }
        if (root._hasCurrent) {
            const current = root._currentIsA;
            root._resetReveal(current);
            const reveal = root._reveal(current);
            reveal.visible = true;
            reveal.opacity = 1;
            root._slot(current).scale = 1;
        }
        if (root._waitingIncoming)
            root._resetReveal(root._incomingIsA);
    }
    onWidthChanged: root._refreshGeometry()
    onHeightChanged: root._refreshGeometry()
    onSourceChanged: root._scheduleApply()
    onKindChanged: root._scheduleApply()
    onProgressChanged: root._applyProgress(root.progress)
    Component.onCompleted: root._scheduleApply()
    NumberAnimation {
        id: progressAnim
        target: root
        property: "progress"
        from: 0
        to: 1
        running: false
        duration: Appearance.anim.large
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.emphasizedCurve
        onFinished: root._finishTransition()
    }
    Item {
        id: revealA
        x: 0
        y: 0
        width: root.width
        height: root.height
        clip: true
        visible: false
        opacity: 0
        WallpaperSlot {
            id: slotA
            x: 0
            y: 0
            width: root.width
            height: root.height
            playing: root.playing
            transformOrigin: Item.Center
            onReadyChanged: root._onSlotStateChanged()
            onFailedChanged: root._onSlotStateChanged()
        }
    }
    Item {
        id: revealB
        x: 12
        y: 0
        width: root.width
        height: root.height
        clip: true
        visible: false
        opacity: 0
        WallpaperSlot {
            id: slotB
            x: 0
            y: 0
            width: root.width
            height: root.height
            playing: root.playing
            transformOrigin: Item.Center
            onReadyChanged: root._onSlotStateChanged()
            onFailedChanged: root._onSlotStateChanged()
        }
    }
}
