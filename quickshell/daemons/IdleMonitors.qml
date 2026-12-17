pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import "../services/IdleActions.js" as IdleActions

// Idle timeouts from Config.general.idle.timeouts driven by Hyprland's
// idle-notify protocol.
Singleton {
    id: root

    readonly property bool hasPlayingPlayer: (Player.players || []).some(player => player && player.isPlaying)
    readonly property bool charging: !Battery.onBattery
    readonly property bool globallyEnabled: !IdleInhibit.active
        && !(Config.general.idle.inhibitWhenAudio && root.hasPlayingPlayer)
        && !(Config.general.idle.inhibitWhenCharging && root.charging)

    function dispatchAction(action): void {
        const classified = IdleActions.classifyIdleAction(action);
        if (!classified)
            return;
        if (classified.kind === "lock") {
            SessionManager.lock();
        } else if (classified.kind === "unlock") {
            SessionManager.unlock();
        } else if (classified.kind === "dpms") {
            Hypr.dispatch('hl.dsp.dpms({ action = "' + (classified.enable ? "enable" : "disable") + '" })');
        } else if (classified.kind === "command") {
            if (typeof classified.command === "string") {
                if (!SessionManager.exec([classified.command]))
                    Hypr.dispatch(classified.command);
            } else if (!SessionManager.exec(classified.command)) {
                Quickshell.execDetached(classified.command);
            }
        }
    }

    Variants {
        model: Config.general.idle.timeouts

        IdleMonitor {
            id: monitor
            required property var modelData

            readonly property bool entryEnabled: modelData.enabled ?? true
            readonly property bool inhibitAudio: modelData.inhibitWhenAudio ?? false
            readonly property bool inhibitCharging: modelData.inhibitWhenCharging ?? false

            enabled: root.globallyEnabled && monitor.entryEnabled
                && !(monitor.inhibitAudio && root.hasPlayingPlayer)
                && !(monitor.inhibitCharging && root.charging)
            timeout: monitor.modelData.timeout ?? 300
            respectInhibitors: monitor.modelData.respectInhibitors ?? true

            onIsIdleChanged: {
                if (monitor.enabled)
                    root.dispatchAction(monitor.isIdle ? monitor.modelData.idleAction : monitor.modelData.returnAction);
            }
        }
    }

    Connections {
        target: SessionManager

        function onAboutToSleep(): void {
            if (Config.general.idle.lockBeforeSleep)
                SessionManager.lock();
        }
    }
}
