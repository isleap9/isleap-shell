import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.modules.settings.pages

// Minimal headless probe used by tests/settings-reset-runtime-smoke.sh to
// instantiate the real settings pages and run their resetPage() through IPC,
// verifying that every reset persists through Config/Appearance layers.
ShellRoot {
    Item {
        id: hiddenPages
        width: 1
        height: 1
        visible: false

        BackgroundPage { id: backgroundPage }
        SidebarPage { id: sidebarPage }
        OsdPage { id: osdPage }
        SessionPage { id: sessionPage }
        AppsPage { id: appsPage }
        LanguageRegionPage { id: languagePage }
        AppearancePage { id: appearancePage }
        AnimationsPage { id: animationsPage }
        WallpaperPage { id: wallpaperPage }
        FileManagerPage { id: fileManagerPage }
        TokensPage { id: tokensPage }
    }

    IpcHandler {
        target: "resetprobe"

        function reset(name: string): string {
            let page = null;
            switch (name) {
            case "background": page = backgroundPage; break;
            case "sidebar": page = sidebarPage; break;
            case "osd": page = osdPage; break;
            case "session": page = sessionPage; break;
            case "apps": page = appsPage; break;
            case "language": page = languagePage; break;
            case "appearance": page = appearancePage; break;
            case "animations": page = animationsPage; break;
            case "wallpaper": page = wallpaperPage; break;
            case "files": page = fileManagerPage; break;
            case "tokens": page = tokensPage; break;
            default: return "unknown:" + name;
            }
            if (!page || typeof page.resetPage !== "function")
                return "missing:" + name;
            page.resetPage();
            return "ok";
        }

        function fontUi(): string { return String(Config.appearance.fontUi) }
        function fontMono(): string { return String(Config.appearance.fontMono) }
        function tokenValue(path: string): string {
            return String(Appearance.tokenValue("", path));
        }
        function tokenOverridden(path: string): bool {
            return Appearance.hasTokenOverride("", path);
        }
    }
}
