import QtQuick
import qs.components
import qs.config
import qs.services

// Draggable arrangement diagram of the live monitors with magnetic snapping.
// Dragging changes the monitor's position (committed by the page); clicking
// selects it and makes it the main monitor.
Item {
    id: diagram

    property string selectedName: ""
    property string mainName: ""

    signal monitorSelected(string name)
    signal monitorMoveRequested(string name, string position)
    signal identifyRequested(string name)

    property string dragName: ""
    property bool dragMoved: false
    property real dragDX: 0
    property real dragDY: 0
    property real dragPressX: 0
    property real dragPressY: 0
    readonly property int dragThreshold: 6
    readonly property int snapDistance: 20

    implicitHeight: 240
    implicitWidth: 400

    readonly property var monitors: Displays.monitors
    readonly property var boxes: monitors.map(m => ({
        m,
        x: m.x,
        y: m.y,
        w: m.width / (m.scale || 1),
        h: m.height / (m.scale || 1)
    }))
    readonly property real minX: Math.min(...boxes.map(b => b.x), 0)
    readonly property real minY: Math.min(...boxes.map(b => b.y), 0)
    readonly property real spanW: Math.max(...boxes.map(b => b.x + b.w), 1) - minX
    readonly property real spanH: Math.max(...boxes.map(b => b.y + b.h), 1) - minY
    readonly property real k: Math.min((width - 8) / spanW, (height - 8) / spanH)
    readonly property real offX: (width - spanW * k) / 2
    readonly property real offY: (height - spanH * k) / 2

    function visualX(lx) { return offX + (lx - minX) * k + 3 }
    function visualY(ly) { return offY + (ly - minY) * k + 3 }
    function logicalX(vx) { return k > 0 ? (vx - 3 - offX) / k + minX : 0 }
    function logicalY(vy) { return k > 0 ? (vy - 3 - offY) / k + minY : 0 }

    function boxFor(name) {
        for (const b of boxes) if (b.m.name === name) return b;
        return null;
    }

    function clampPosition(v) {
        return Math.max(-20000, Math.min(20000, v));
    }

    function snapAxis(value, size, targets) {
        let best = value;
        let guide = null;
        let bestDist = snapDistance + 1;
        const anchors = [0, size, size / 2];
        for (const t of targets) {
            for (const a of anchors) {
                const pos = t - a;
                const dist = Math.abs(pos - value);
                if (dist <= snapDistance && dist < bestDist) {
                    bestDist = dist;
                    best = pos;
                    guide = t;
                }
            }
        }
        return { pos: best, guide: guide };
    }

    readonly property var dragCandidate: {
        const name = dragName;
        if (name === "" || !dragMoved)
            return null;
        const box = boxFor(name);
        if (!box)
            return null;
        let x = logicalX(visualX(box.x) + dragDX);
        let y = logicalY(visualY(box.y) + dragDY);
        if (!isFinite(x) || !isFinite(y))
            return null;
        const targetsX = [];
        const targetsY = [];
        for (const b of boxes) {
            if (b.m.name === name || b.m.disabled === true) continue;
            targetsX.push(b.x, b.x + b.w, b.x + b.w / 2);
            targetsY.push(b.y, b.y + b.h, b.y + b.h / 2);
        }
        const sx = snapAxis(x, box.w, targetsX);
        const sy = snapAxis(y, box.h, targetsY);
        x = clampPosition(Math.round(sx.pos));
        y = clampPosition(Math.round(sy.pos));
        const other = Displays.overlapsAt(name, x, y);
        return {
            name: name, x: x, y: y, text: x + "x" + y,
            valid: other === "", other: other,
            guideX: sx.guide, guideY: sy.guide
        };
    }

    function startDrag(name, x, y) {
        dragName = name;
        dragMoved = false;
        dragDX = 0;
        dragDY = 0;
        dragPressX = x;
        dragPressY = y;
    }

    function moveDrag(x, y) {
        if (dragName === "") return;
        const dx = x - dragPressX;
        const dy = y - dragPressY;
        if (!dragMoved && Math.hypot(dx, dy) <= dragThreshold) return;
        dragMoved = true;
        dragDX = dx;
        dragDY = dy;
    }

    function endDrag() {
        dragName = "";
        dragDX = 0;
        dragDY = 0;
    }

    function dropMonitor() {
        const cand = dragCandidate;
        const moved = dragMoved;
        endDrag();
        if (!moved || cand === null)
            return;
        monitorMoveRequested(cand.name, cand.text);
    }

    Repeater {
        model: diagram.boxes

        delegate: Rectangle {
            id: screenBox

            required property var modelData
            readonly property var mon: modelData.m
            readonly property bool isMain: mon.name === diagram.mainName
            readonly property bool isSelected: mon.name === diagram.selectedName
            readonly property bool hasBar: !(Config.monitors.barHidden ?? []).includes(mon.name)
            readonly property bool isDragged: diagram.dragName === mon.name
            readonly property var cand: screenBox.isDragged ? diagram.dragCandidate : null
            readonly property bool dropBad: screenBox.cand !== null && !screenBox.cand.valid

            x: diagram.visualX(modelData.x) + (screenBox.isDragged ? diagram.dragDX : 0)
            y: diagram.visualY(modelData.y) + (screenBox.isDragged ? diagram.dragDY : 0)
            width: Math.max(40, modelData.w * diagram.k - 6)
            height: Math.max(40, modelData.h * diagram.k - 6)
            z: screenBox.isDragged ? 1 : 0
            radius: 14
            antialiasing: true
            color: screenBox.isDragged ? Colors.primary_container
                : screenBox.isMain ? Colors.secondary_container
                : Colors.surface_container
            border.width: screenBox.dropBad || screenBox.cand !== null ? 3
                : screenBox.isMain || screenBox.isSelected ? 3
                : boxArea.containsMouse ? 2 : 1
            border.color: screenBox.dropBad ? Colors.error
                : screenBox.cand !== null ? Colors.primary
                : screenBox.isMain || screenBox.isSelected ? Colors.primary
                : boxArea.containsMouse ? Colors.outline : Colors.outline_variant

            Behavior on x {
                enabled: !screenBox.isDragged
                NumberAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }
            Behavior on y {
                enabled: !screenBox.isDragged
                NumberAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: -5
                radius: 18
                antialiasing: true
                color: "transparent"
                border.width: 2
                border.color: Colors.primary
                opacity: 0.45
                visible: screenBox.isSelected && !screenBox.isMain
            }

            MouseArea {
                id: boxArea
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: screenBox.isDragged && diagram.dragMoved
                    ? Qt.ClosedHandCursor
                    : boxArea.containsMouse ? Qt.PointingHandCursor : Qt.ArrowCursor

                onPressed: mouse => {
                    const p = boxArea.mapToItem(diagram, mouse.x, mouse.y);
                    diagram.startDrag(screenBox.mon.name, p.x, p.y);
                }
                onPositionChanged: mouse => {
                    if (!boxArea.pressed) return;
                    const p = boxArea.mapToItem(diagram, mouse.x, mouse.y);
                    diagram.moveDrag(p.x, p.y);
                }
                onReleased: diagram.dropMonitor()
                onCanceled: diagram.endDrag()
                onClicked: {
                    if (diagram.dragMoved) {
                        diagram.dragMoved = false;
                        return;
                    }
                    diagram.monitorSelected(screenBox.mon.name);
                }
            }

            Rectangle {
                visible: screenBox.hasBar
                x: Config.bar.edge === "left" ? 8
                    : Config.bar.edge === "right" ? parent.width - 14 : 10
                y: Config.bar.edge === "top" ? 8
                    : Config.bar.edge === "bottom" ? parent.height - 14 : 10
                width: Config.bar.edge === "left" || Config.bar.edge === "right"
                    ? 6 : parent.width - 20
                height: Config.bar.edge === "left" || Config.bar.edge === "right"
                    ? parent.height - 20 : 6
                radius: 3
                color: screenBox.isMain ? Colors.primary : Colors.on_surface_variant
                opacity: 0.6
            }

            Column {
                anchors.centerIn: parent
                spacing: 2

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: (screenBox.isMain ? "★ " : "") + screenBox.mon.name
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 14
                    font.weight: Font.Bold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: `${screenBox.mon.width}×${screenBox.mon.height} · ${Math.round(screenBox.mon.refreshRate)} Hz`
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 10
                }
                PillButton {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: screenBox.isSelected
                    text: "Identify"
                    icon: "sensors"
                    onClicked: diagram.identifyRequested(screenBox.mon.name)
                }
            }

            Rectangle {
                id: posChip
                readonly property var cand: screenBox.cand
                visible: posChip.cand !== null
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 4
                width: chipRow.implicitWidth + 16
                height: 22
                radius: 11
                color: Colors.surface_container_lowest
                border.width: 1
                border.color: screenBox.dropBad ? Colors.error : Colors.primary

                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: posChip.cand ? posChip.cand.text : ""
                        color: screenBox.dropBad ? Colors.error : Colors.primary
                        font.family: Appearance.fonts.mono
                        font.pixelSize: 10
                        font.weight: Font.Bold
                    }
                    Text {
                        visible: screenBox.dropBad
                        text: "overlap"
                        color: Colors.error
                        font.family: Appearance.fonts.ui
                        font.pixelSize: 10
                        font.weight: Font.Bold
                    }
                }
            }
        }
    }

    Rectangle {
        readonly property var cand: diagram.dragCandidate
        visible: cand !== null && cand.guideX !== null
        x: visible ? diagram.visualX(cand.guideX) : 0
        y: 0
        width: 1
        height: diagram.height
        color: Colors.primary
        opacity: 0.8
    }

    Rectangle {
        readonly property var cand: diagram.dragCandidate
        visible: cand !== null && cand.guideY !== null
        x: 0
        y: visible ? diagram.visualY(cand.guideY) : 0
        width: diagram.width
        height: 1
        color: Colors.primary
        opacity: 0.8
    }

    Text {
        anchors.centerIn: parent
        visible: diagram.monitors.length === 0
        text: "Reading monitors…"
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.secondary
    }
}
