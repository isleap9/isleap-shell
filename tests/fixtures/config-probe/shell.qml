import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Minimal headless shell used by tests/config-runtime-smoke.sh to exercise
// per-monitor Config/Appearance proxies and SparseJsonLayer at runtime.
ShellRoot {
    IpcHandler {
        target: "probe"

        function cfgGlobalEdge(): string { return String(Config.bar.edge) }
        function cfgEdge(name: string): string { return String(Config.forScreen(name).bar.edge) }
        function cfgThickness(name: string): string { return String(Config.forScreen(name).bar.thickness) }
        function setCfgEdge(name: string, edge: string): void { Config.forScreen(name).bar.edge = edge }
        function setCfgBarRaw(name: string, value: int): void { Config.forScreen(name).bar = value }
        function cfgError(name: string): string { return Config.screenError(name) }
        function cfgResetOption(name: string, path: string): void { Config.resetScreenOption(name, path) }
        function cfgReset(name: string): void { Config.resetScreen(name) }
        function hasCfgOverride(name: string, path: string): bool {
            return Config.hasScreenOverride(name, path);
        }
        function hasCfgOverrideInvalid(): string {
            return [
                String(Config.hasScreenOverride(null, "bar.edge")),
                String(Config.hasScreenOverride(undefined, "bar.edge")),
                String(Config.hasScreenOverride("../DP-1", "bar.edge")),
                String(Config.hasScreenOverride("", "bar.edge")),
                String(Config.hasScreenOverride("S7", "")),
                String(Config.hasScreenOverride("S7", "bar.workspaces"))
            ].join("|");
        }
        function batchSet(contrast: string, autoHide: bool, hoverDelay: string): void {
            Config.batchUpdate(() => {
                Config.appearance.contrast = Number(contrast);
                Config.bar.autoHide = autoHide;
                Config.drawers.hoverDelayMs = Number(hoverDelay);
            });
        }

        function configInvalidErrors(): string {
            return [Config.screenError(null), Config.screenError(undefined), Config.screenError(123),
                Config.screenError(true), Config.screenError("../DP-1")].join("|");
        }
        function configInvalidRead(): string {
            return [String(Config.forScreen(null).bar.edge), String(Config.forScreen(undefined).bar.edge),
                String(Config.forScreen(123).bar.edge), String(Config.forScreen(true).bar.edge)].join("|");
        }
        function configInvalidWrites(): void {
            Config.forScreen(null).bar.edge = "bottom";
            Config.forScreen(undefined).bar.edge = "bottom";
            Config.forScreen(123).bar.edge = "bottom";
            Config.forScreen(true).bar.edge = "bottom";
            Config.forScreen("../DP-1").bar.edge = "bottom";
            Config.resetScreen(null);
            Config.resetScreen(undefined);
            Config.resetScreen(123);
            Config.resetScreenOption(null, "bar.edge");
            Config.resetScreenOption(true, "bar.edge");
        }

        function globalTokenCard(): string { return String(Appearance.radii.card) }
        function tokenCard(name: string): string { return String(Appearance.forScreen(name).radii.card) }
        function tokenSmall(name: string): string { return String(Appearance.forScreen(name).radii.small) }
        function tokenError(name: string): string { return Appearance.screenError(name) }
        function setTokenCard(name: string, value: string): void {
            Appearance.forScreen(name).radii.card = Number(value);
        }
        function setGlobalTokenCard(value: string): void {
            Appearance.forScreen("").radii.card = Number(value);
        }
        function tokenResetOption(name: string, path: string): void { Appearance.resetOption(name, path) }
        function tokenReset(name: string): void { Appearance.resetScreen(name) }
        function tokenValueAt(name: string, path: string): string {
            return String(Appearance.tokenValue(name, path));
        }
        function setTokenValue(name: string, path: string, value: string): bool {
            return Appearance.setToken(name, path, Number(value));
        }
        function hasTokenOverride(name: string, path: string): bool {
            return Appearance.hasTokenOverride(name, path);
        }
        function globalTokenValue(path: string): string {
            return String(Appearance.tokenValue("", path));
        }
        function setGlobalTokenValue(path: string, value: string): bool {
            return Appearance.setToken("", path, Number(value));
        }
        function hasGlobalTokenOverride(path: string): bool {
            return Appearance.hasTokenOverride("", path);
        }
        function animSmall(name: string): string { return String(Appearance.forScreen(name).anim.small) }
        function animShared(name: string): int {
            return Appearance.forScreen(name).anim === Appearance.forScreen("").anim
                && Appearance.forScreen(name).anim === Appearance.anim ? 1 : 0;
        }
        function tokenInvalidErrors(): string {
            return [Appearance.screenError(null), Appearance.screenError(undefined), Appearance.screenError(123),
                Appearance.screenError(true), Appearance.screenError("../DP-1")].join("|");
        }
        function tokenInvalidRead(): string {
            return [String(Appearance.forScreen(null).radii.card), String(Appearance.forScreen(undefined).radii.card),
                String(Appearance.forScreen(123).radii.card), String(Appearance.forScreen(true).radii.card)].join("|");
        }
        function tokenInvalidWrites(): void {
            Appearance.forScreen(null).radii.card = 99;
            Appearance.forScreen(undefined).radii.card = 99;
            Appearance.forScreen(123).radii.card = 99;
            Appearance.forScreen(true).radii.card = 99;
            Appearance.forScreen("../DP-1").radii.card = 99;
            Appearance.resetScreen(null);
            Appearance.resetOption(null, "radii.card");
            Appearance.resetScreen(undefined);
            Appearance.resetOption(undefined, "radii.card");
            Appearance.resetScreen(123);
            Appearance.resetOption(true, "radii.card");
        }
    }
}
