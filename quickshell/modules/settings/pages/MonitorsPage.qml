import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Monitor settings (ported from the old dotfiles): arrangement diagram,
// main monitor, popups target, per-monitor bar visibility and every display
// option. Rules live in Displays.qml which writes ~/.config/hypr/modules/monitors.lua.
ColumnLayout {
    id: page
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    property string selectedName: ""
    property bool advanced: false
    property string problem: ""
    property string hint: ""
    property var identifyNames: []

    readonly property var monitors: Displays.monitors
    readonly property string mainName: {
        const screens = Quickshell.screens;
        const chosen = screens.find(s => s.name === Config.monitors.main);
        if (chosen)
            return chosen.name;
        const biggest = [...screens].sort((a, b) => b.width * b.height - a.width * a.height)[0];
        return biggest ? biggest.name : "";
    }
    readonly property var selected: {
        const list = page.monitors;
        for (const m of list) if (m.name === page.selectedName) return m;
        return list.length > 0 ? list[0] : null;
    }
    readonly property string selName: page.selected ? page.selected.name : ""
    readonly property var sel: Displays.desiredFor(page.selName)
    readonly property string selMode: page.sel.mode ? String(page.sel.mode) : ""
    readonly property string selResolution: {
        const r = Displays.modeRes(page.selMode);
        if (r) return r.w + "x" + r.h;
        return page.selected ? String(page.selected.width) + "x" + String(page.selected.height) : "";
    }
    readonly property string selRate: {
        if (page.selMode === "preferred") return "preferred";
        const r = Displays.modeRate(page.selMode);
        if (r !== "") return r;
        return page.selected ? Displays.fmtRate(page.selected.refreshRate) : "";
    }
    readonly property int transformValue: {
        const t = Number(page.sel.transform);
        return isFinite(t) ? t : 0;
    }
    readonly property var resolutionOptions: {
        const out = [];
        for (const r of Displays.uniqueResolutions(page.selected))
            out.push({ value: r, label: String(r).replace("x", " × ") });
        return out;
    }
    readonly property var rateOptions: {
        const out = [{ value: "preferred", label: "Preferred" }];
        for (const r of Displays.ratesFor(page.selected, page.selResolution))
            out.push({ value: r, label: r + " Hz" });
        return out;
    }
    readonly property var mirrorOptions: {
        const out = [{ value: "", label: "None" }];
        for (const m of page.monitors)
            if (m.name !== page.selName) out.push({ value: m.name, label: m.name + " — " + page.label(m) });
        return out;
    }
    readonly property var cmOptions: [
        { value: "auto", label: "Auto" },
        { value: "srgb", label: "sRGB" },
        { value: "dcip3", label: "Display P3" },
        { value: "dp3", label: "DP3" },
        { value: "adobe", label: "Adobe RGB" },
        { value: "wide", label: "Wide gamut" },
        { value: "hdr", label: "HDR (experimental)" },
        { value: "hdredid", label: "HDR from EDID (experimental)" }
    ]
    readonly property string scaleWarning: page.selName !== "" ? Displays.validateScale(page.selName) : ""
    readonly property string overlapWarning: page.selName !== "" ? Displays.validateOverlap(page.selName) : ""
    readonly property bool hdrOn: page.sel.cm === "hdr" || page.sel.cm === "hdredid"

    Component.onCompleted: {
        page.selectDefault();
        Displays.refresh();
    }
    onMonitorsChanged: page.selectDefault()

    function selectDefault(): void {
        if (page.selectedName !== "") return;
        if (page.mainName !== "") page.selectedName = page.mainName;
        else if (page.monitors.length > 0) page.selectedName = page.monitors[0].name;
    }

    function label(m): string {
        if (!m) return "";
        return [m.make, m.model].filter(x => x && x !== "Unknown").join(" ") || m.description || m.name;
    }

    function enabledCount(): int {
        let n = 0;
        for (const m of Displays.monitors) {
            const d = Displays.desired[m.name];
            if (!d || d.disabled !== true) n++;
        }
        return n;
    }

    function scrollTop(): void {
        let item = page;
        while (item) {
            if (item.contentY !== undefined && item.contentHeight !== undefined) {
                item.contentY = 0;
                return;
            }
            item = item.parent;
        }
    }

    function commit(fields, risky, name): void {
        const who = name ? name : page.selName;
        if (who === "") return;
        const wasPending = Displays.pending;
        const before = Displays.clone(Displays.desiredFor(who));
        if (risky === true && !wasPending)
            Displays.snapshot();
        Displays.update(who, fields);
        page.problem = Displays.apply(risky === true);
        if (page.problem !== "") {
            Displays.update(who, before);
            return;
        }
        if (!wasPending && Displays.pending)
            page.scrollTop();
    }

    function setEnabled(on: bool): void {
        if (!on && page.enabledCount() <= 1) {
            page.problem = "You can't disable the only monitor";
            return;
        }
        page.commit({ disabled: !on }, true);
    }

    function setPosition(text: string): void {
        const t = String(text).trim();
        if (!/^-?[0-9]+x-?[0-9]+$/.test(t)) {
            page.problem = "Position should look like 1920x0";
            return;
        }
        page.commit({ position: t }, true);
    }

    function setIcc(text: string): void {
        const t = String(text).trim();
        if (t !== "" && t.charAt(0) !== "/") {
            page.problem = "ICC profile path must be absolute (start with /)";
            return;
        }
        page.commit({ icc: t }, false);
    }

    function setResolution(res: string): void {
        const rates = Displays.ratesFor(page.selected, res);
        let rate = page.selRate;
        if (rate === "preferred" || !rates.includes(rate))
            rate = rates.length > 0 ? rates[0] : "";
        page.commit({ mode: rate === "" ? "preferred" : res + "@" + rate }, true);
    }

    function setRate(v: string): void {
        page.commit({ mode: v === "preferred" ? "preferred" : page.selResolution + "@" + v }, true);
    }

    function identify(name: string): void {
        if (!name) return;
        const list = page.identifyNames.filter(n => n !== name);
        list.push(name);
        page.identifyNames = list;
    }

    function stopIdentify(name: string): void {
        page.identifyNames = page.identifyNames.filter(n => n !== name);
    }

    function resetPage(): void {
        Config.batchUpdate(() => {
            Config.monitors.main = Defaults.monitors.main;
            Config.monitors.barHidden = Defaults.monitors.barHidden.slice();
            Config.monitors.popups = Defaults.monitors.popups;
        });
        page.selectedName = "";
        page.advanced = false;
        page.problem = "";
        page.hint = "";
        Displays.refresh();
    }

    Connections {
        target: Displays
        function onReverted() {
            page.hint = "Changes reverted";
            page.problem = "";
            hintTimer.restart();
        }
        function onIdentifyRequested(name) { page.identify(name); }
    }

    Timer { id: hintTimer; interval: 3500; onTriggered: page.hint = "" }

    Connections {
        target: Quickshell
        function onScreensChanged() {
            page.identifyNames = page.identifyNames.filter(n => Quickshell.screens.some(s => s.name === n));
        }
    }

    StyledRect {
        visible: Displays.pending
        Layout.fillWidth: true
        implicitHeight: 68
        radius: screenTokens.radii.card
        color: Colors.primary_container
        border.width: 1
        border.color: Colors.primary

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 12
            spacing: 12

            MaterialIcon {
                icon: "timer"
                size: 24
                color: Colors.on_primary_container
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: "Reverting in " + Displays.revertIn + " s unless you keep the new settings"
                    color: Colors.on_primary_container
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.body
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: Displays.synced ? "Applied — check the screens" : "Waiting for Hyprland to apply the new monitors.lua…"
                    color: Colors.on_primary_container
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.caption
                    elide: Text.ElideRight
                }
            }

            PillButton {
                text: "Keep changes"
                filled: true
                onClicked: Displays.keep()
            }
            PillButton {
                text: "Revert now"
                onClicked: Displays.revert()
            }
        }
    }

    Text {
        visible: page.hint !== ""
        Layout.fillWidth: true
        text: page.hint
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
    }

    Text {
        visible: page.problem !== ""
        Layout.fillWidth: true
        text: page.problem
        color: Colors.error
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
        wrapMode: Text.Wrap
    }

    Card {
        Layout.fillWidth: true
        title: "Your monitors"
        subtitle: "Drag a monitor to arrange it — edges and centers snap. Click one to select it and make it your main monitor."

        MonitorDiagram {
            Layout.fillWidth: true
            selectedName: page.selName
            mainName: page.mainName
            onMonitorSelected: name => {
                page.selectedName = name;
                Config.monitors.main = name;
            }
            onMonitorMoveRequested: (name, position) => page.commit({ position: position }, true, name)
            onIdentifyRequested: name => page.identify(name)
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Main monitor"
        subtitle: "Controls which display is preferred for shell popups."

        SettingRow {
            Layout.fillWidth: true
            icon: "star"
            label: "Main monitor"
            description: Config.monitors.main === "" ? "Not set — using the biggest screen" : ""

            Segmented {
                options: page.monitors.map(m => ({ value: m.name, label: m.name }))
                value: page.mainName
                onSelected: value => Config.monitors.main = value
            }
        }

        SettingRow {
            Layout.fillWidth: true
            icon: "menu"
            label: "Open popups on"
            description: Config.monitors.popups === "main"
                ? "Launcher, control center and notifications always open on the main monitor"
                : "They open on the monitor you're working on"

            Segmented {
                segmentWidth: 120
                options: [
                    { value: "focused", label: "Focused monitor" },
                    { value: "main", label: "Main monitor" }
                ]
                value: Config.monitors.popups
                onSelected: value => Config.monitors.popups = value
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Bar visibility"
        subtitle: "Choose which monitors show the bar."

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            Repeater {
                model: page.monitors

                delegate: SettingRow {
                    id: barRow

                    required property var modelData
                    Layout.fillWidth: true
                    icon: "toolbar"
                    label: `${barRow.modelData.name} — ${page.label(barRow.modelData)}`
                    description: barRow.modelData.name === page.mainName ? "Main monitor" : ""

                    M3Switch {
                        checked: !(Config.monitors.barHidden ?? []).includes(barRow.modelData.name)
                        onToggled: checked => {
                            const hidden = (Config.monitors.barHidden ?? []).filter(n => n !== barRow.modelData.name);
                            if (!checked)
                                hidden.push(barRow.modelData.name);
                            Config.monitors.barHidden = hidden;
                        }
                    }
                }
            }
        }
    }

    MonitorDisplayCard {
        Layout.fillWidth: true
        controller: page
    }

    MonitorAdvancedCard {
        Layout.fillWidth: true
        controller: page
    }

    Variants {
        model: page.identifyNames

        PanelWindow {
            id: idWin

            required property string modelData
            readonly property var monScreen: Quickshell.screens.find(s => s.name === idWin.modelData)

            screen: idWin.monScreen ? idWin.monScreen : Quickshell.screens[0]
            visible: idWin.monScreen !== undefined
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "isleap-identify"
            mask: Region {}

            Timer {
                interval: 3000
                running: true
                onTriggered: page.stopIdentify(idWin.modelData)
            }

            StyledRect {
                anchors.centerIn: parent
                width: Math.min(parent.width - 120, 560)
                height: 200
                radius: 28
                color: Colors.surface
                border.width: 3
                border.color: Colors.primary

                Text {
                    anchors.centerIn: parent
                    text: idWin.modelData
                    color: Colors.primary
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: 96
                    font.weight: Font.Black
                }
            }
        }
    }
}
