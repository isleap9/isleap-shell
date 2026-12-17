pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "../../services/LauncherSearch.js" as Search
import "../../services/QalcParse.js" as QalcParse
import "launcher"

// Launcher content: result list on top, filter chips, search field at bottom.
// Intrinsic height drives the DrawerHost launcher drawer height.
Item {
    id: root
    readonly property string windowScreenName: QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : ""
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property bool active: false
    property string category: "All"
    property int selectedIndex: 0

    readonly property int rowHeight: 64
    readonly property int searchHeight: 64
    readonly property int chipsHeight: 36
    readonly property int groupGap: 8
    readonly property int maxVisibleRows: Math.max(1, screenCfg.launcher.maxResults || 4)
    readonly property var categories: ["All", "Apps", "Actions", "Clipboard", "Wallpapers"]
    readonly property string searchText: searchField.text
    readonly property var parsedQuery: Search.parseQuery(searchField.text, root.screenCfg)
    readonly property bool wallpaperMode: root.parsedQuery.mode === "wallpaper"
        || (root.category === "Wallpapers" && root.parsedQuery.mode === "auto")
    readonly property string wallpaperQuery: root.parsedQuery.mode === "wallpaper"
        ? root.parsedQuery.query
        : (root.category === "Wallpapers" && root.parsedQuery.mode === "auto" ? root.searchText : "")
    readonly property bool wallpaperFuzzy: screenCfg.launcher.useFuzzy.wallpapers
    readonly property int expandedWidth: 1040

    readonly property var results: {
        const revision = Apps.applications.length; // re-evaluate once desktop entries load
        const schemeRevision = Schemes.schemes.length + Schemes.currentName.length
            + Schemes.currentFlavour.length + Schemes.currentVariant.length;
        const clipboardRevision = Clipboard.entries.length + (Clipboard.available ? 1 : 0) + (Clipboard.loading ? 2 : 0);
        if (root.wallpaperMode)
            return [];
        const parsed = root.parsedQuery;
        if (parsed.mode === "apps")
            return Apps.search(parsed.query, parsed.field, parsed.terminalOnly, 1000);
        if (parsed.mode === "actions")
            return LauncherActions.search(parsed.query, screenCfg.launcher.useFuzzy.actions, 1000);
        if (parsed.mode === "calc") {
            const trimmed = parsed.query.trim();
            const calcText = QalcParse.displayText({
                expression: trimmed, pending: Qalculate.pending,
                error: Qalculate.error, errorText: Qalculate.errorText, result: Qalculate.result
            });
            const raw = Qalculate.pending ? "" : Qalculate.rawResult;
            return [{
                kind: "calc", id: "calc:" + trimmed, appId: "", name: calcText,
                description: trimmed, icon: "function", iconImage: "", emoji: "",
                copyText: raw, payload: null, rawResult: raw,
                expression: trimmed, calcError: Qalculate.error, calcEmpty: trimmed === "",
                calcPending: Qalculate.pending
            }];
        }
        if (parsed.mode === "emoji")
            return Apps.emojiResults(parsed.query, 1000);
        if (parsed.mode === "scheme")
            return Schemes.searchSchemes(parsed.query, screenCfg.launcher.useFuzzy.schemes, 1000);
        if (parsed.mode === "variant")
            return Schemes.searchVariants(parsed.query, screenCfg.launcher.useFuzzy.variants, 1000);
        switch (root.category) {
        case "Actions":
            return LauncherActions.search(root.searchText, screenCfg.launcher.useFuzzy.actions, 1000);
        case "Clipboard":
            return Clipboard.search(root.searchText, 1000);
        default:
            return Apps.search(root.searchText, "", false, 1000);
        }
    }
    readonly property int rowsCount: Math.max(1, Math.min(results.length, root.maxVisibleRows))
    readonly property int listHeight: rowsCount * rowHeight
    readonly property int contentHeight: root.wallpaperMode ? wallpaperGrid.implicitHeight : root.listHeight
    readonly property bool overflow: results.length > root.maxVisibleRows
    readonly property var emptyState: {
        const parsed = root.parsedQuery;
        if (root.category === "Clipboard" && parsed.mode === "auto")
            return {
                icon: "content_paste_off",
                title: Clipboard.available ? (Clipboard.loading ? "Loading clipboard…" : "No clipboard history") : "Clipboard history unavailable",
                subtitle: Clipboard.available ? "Copy something to see it here" : "Install cliphist and wl-copy to enable clipboard history"
            };
        if (parsed.mode === "calc")
            return { icon: "calculate", title: "Type an expression to calculate", subtitle: "Try 12 * (3 + 4)" };
        if (parsed.mode === "emoji")
            return { icon: "mood", title: "No emoji found", subtitle: "Try searching for something else" };
        if (parsed.mode === "scheme" || parsed.mode === "variant")
            return { icon: "palette", title: Schemes.loading ? "Loading…" : (Schemes.error !== "" ? Schemes.error : "No results"),
                subtitle: Schemes.error !== "" ? "Check that the isleap CLI is installed" : "Try searching for something else" };
        if (parsed.mode === "actions" || (root.category === "Actions" && parsed.mode === "auto"))
            return { icon: "bolt", title: "No actions found", subtitle: "Try searching for something else" };
        return { icon: "manage_search", title: "No results", subtitle: "Try searching for something else" };
    }
    readonly property string placeholder: root.wallpaperMode ? "Search wallpapers…"
        : root.parsedQuery.mode === "calc" ? "Type an expression, e.g. 12 * (3 + 4)"
        : root.parsedQuery.mode === "scheme" ? "Search colour schemes…"
        : root.parsedQuery.mode === "variant" ? "Search Material 3 variants…"
        : root.parsedQuery.mode === "emoji" ? "Search emoji…"
        : root.parsedQuery.mode === "actions" ? "Search actions…"
        : "Search apps, or type \">\" for commands, = calculator, :w wallpapers..."

    readonly property int chipsBlock: screenCfg.launcher.showChips ? root.groupGap + root.chipsHeight : 0

    implicitWidth: (root.wallpaperMode ? root.expandedWidth : screenCfg.drawers.launcherWidth) - 24
    implicitHeight: root.contentHeight + chipsBlock + groupGap + searchHeight

    onResultsChanged: {
        selectedIndex = Math.max(0, Math.min(selectedIndex, Math.max(0, results.length - 1)));
        Qt.callLater(() => resultsView.ensureSelected());
    }

    property string _pickerMode: ""

    onParsedQueryChanged: {
        const mode = root.parsedQuery.mode;
        if (mode === "calc")
            Qalculate.evaluate(root.parsedQuery.query);
        if ((mode === "scheme" || mode === "variant") && mode !== root._pickerMode)
            Schemes.refresh();
        root._pickerMode = mode;
    }

    onActiveChanged: {
        if (active) { reset(); searchField.focusInput(); Clipboard.refresh(); }
    }

    onWallpaperModeChanged: {
        if (root.wallpaperMode)
            Wallpapers.refresh();
    }

    Component.onCompleted: {
        if (active)
            searchField.focusInput();
    }

    function reset(): void {
        searchField.clear(); category = "All"; selectedIndex = 0; wallpaperGrid.reset();
    }

    function setCategory(name: string): void {
        if (Search.parseQuery(searchField.text, root.screenCfg).mode !== "auto")
            searchField.clear();
        category = name;
        selectedIndex = 0;
        if (name === "Wallpapers") { Wallpapers.refresh(); wallpaperGrid.reset(); }
        else if (name === "Clipboard") Clipboard.refresh();
        searchField.focusInput();
    }

    function moveGrid(dx: int, dy: int): void {
        wallpaperGrid.move(dx, dy);
    }

    function activateCurrent(): void {
        if (root.wallpaperMode) {
            wallpaperGrid.activateSelected();
            return;
        }
        root.activateIndex(root.selectedIndex);
    }

    function cycleCategory(delta: int): void {
        const index = categories.indexOf(category);
        const next = ((index + delta) % categories.length + categories.length) % categories.length;
        setCategory(categories[next]);
    }

    function moveSelection(delta: int): void {
        if (results.length === 0)
            return;
        selectedIndex = (selectedIndex + delta + results.length) % results.length;
    }

    function activateIndex(index: int): void {
        if (index < 0 || index >= results.length)
            return;
        const result = results[index];
        if (result.kind === "action") { LauncherActions.execute(result.payload); return; }
        if (result.kind === "scheme") { Schemes.applyScheme(result); return; }
        if (result.kind === "variant") { Schemes.applyVariant(result); return; }
        if (result.kind === "clipboard") { Clipboard.copy(result.payload); return; }
        if (Apps.activate(result))
            Drawers.close();
    }

    // Handles LauncherActions.autocompleteRequested and closeRequested.
    Connections {
        target: LauncherActions
        function onAutocompleteRequested(text: string): void { searchField.setText(text); searchField.focusInput(); root.selectedIndex = 0; }
        function onCloseRequested(): void { Drawers.close(); }
    }

    Connections {
        target: Schemes
        function onCloseRequested(): void { Drawers.close(); }
    }

    Connections {
        target: Clipboard
        function onCloseRequested(): void { Drawers.close(); }
    }

    // ---- Result list -------------------------------------------------------
    LauncherResults {
        id: resultsView

        width: root.width
        height: root.listHeight
        results: root.results
        selectedIndex: root.selectedIndex
        maxVisibleRows: root.maxVisibleRows
        rowHeight: root.rowHeight
        active: root.active
        wallpaperMode: root.wallpaperMode
        emptyIcon: root.emptyState.icon
        emptyTitle: root.emptyState.title
        emptySubtitle: root.emptyState.subtitle
        modeKey: root.parsedQuery.mode + "|" + root.category
        opacity: root.wallpaperMode ? 0 : 1

        onIndexHovered: function(index) {
            root.selectedIndex = index;
        }
        onActivated: function(index) {
            root.activateIndex(index);
        }
    }

    // ---- Wallpaper grid ----------------------------------------------------
    WallpaperGrid {
        id: wallpaperGrid

        visible: opacity > 0.001
        opacity: root.wallpaperMode ? 1 : 0
        active: root.active && root.wallpaperMode
        y: 0
        width: root.width
        height: root.contentHeight
        query: root.wallpaperQuery
        fuzzy: root.wallpaperFuzzy
        onActivated: Drawers.close()

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    // ---- Filter chips ------------------------------------------------------
    LauncherChips {
        visible: screenCfg.launcher.showChips
        y: root.contentHeight + root.groupGap
        categories: root.categories
        current: root.category
        wallpaperMode: root.wallpaperMode
        mode: root.parsedQuery.mode

        onSelected: function(name) {
            root.setCategory(name);
        }
    }

    // ---- Search field ------------------------------------------------------
    LauncherSearchField {
        id: searchField

        y: root.height - height
        width: root.width
        height: root.searchHeight
        wallpaperMode: root.wallpaperMode
        placeholder: root.placeholder

        onTextEdited: root.selectedIndex = 0
        onAccepted: root.activateCurrent()
        onEscapePressed: Drawers.close()
        onMove: function(dx, dy) {
            if (root.wallpaperMode)
                root.moveGrid(dx, dy);
            else if (dy !== 0)
                root.moveSelection(dy);
        }
        onTabPressed: function(shift) {
            if (screenCfg.launcher.vimKeybinds && !root.wallpaperMode)
                root.moveSelection(shift ? -1 : 1);
            else
                root.cycleCategory(shift ? -1 : 1);
        }
    }
}
