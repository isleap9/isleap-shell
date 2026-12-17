import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Theme card driven by the isleap CLI scheme catalog: dynamic wallpaper
// schemes plus named presets, flavours, modes, Matugen variants and contrast.
Card {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    readonly property string cliPath: Quickshell.env("HOME") + "/Documents/GitHub/isleap-shell/scripts/isleap"

    property var catalog: ({ schemes: [], variants: [] })
    property bool catalogLoaded: false

    readonly property var fallbackSchemes: [
        {
            name: "dynamic",
            flavours: [
                { name: "default", modes: ["light", "dark"] },
                { name: "hard", modes: ["light", "dark"] }
            ]
        }
    ]

    readonly property var schemeEntries: {
        const source = (root.catalogLoaded && root.catalog.schemes && root.catalog.schemes.length > 0)
            ? root.catalog.schemes.slice()
            : root.fallbackSchemes.slice();
        source.sort((a, b) => {
            if (a.name === "dynamic" && b.name !== "dynamic")
                return -1;
            if (b.name === "dynamic" && a.name !== "dynamic")
                return 1;
            return String(a.name).localeCompare(String(b.name));
        });
        return source;
    }

    readonly property var schemeOptions: root.schemeEntries.map(scheme => ({
        value: scheme.name,
        label: root.schemeLabel(scheme.name)
    }))

    readonly property var activeScheme: root.findScheme(Config.appearance.schemeName || "dynamic")

    readonly property var flavourEntries: root.activeScheme && root.activeScheme.flavours
        ? root.activeScheme.flavours : []

    readonly property var activeFlavour: {
        const entries = root.flavourEntries;
        for (let i = 0; i < entries.length; i++) {
            if (entries[i].name === Config.appearance.schemeFlavour)
                return entries[i];
        }
        return entries.length > 0 ? entries[0] : ({ name: "default", modes: ["dark", "light"] });
    }

    readonly property var availableModes: {
        const modes = root.activeFlavour && Array.isArray(root.activeFlavour.modes)
            ? root.activeFlavour.modes : ["dark", "light"];
        const ordered = [];
        if (modes.indexOf("dark") !== -1)
            ordered.push("dark");
        if (modes.indexOf("light") !== -1)
            ordered.push("light");
        return ordered.length > 0 ? ordered : ["dark"];
    }

    readonly property var flavourOptions: root.flavourEntries.map(flavour => ({
        value: flavour.name,
        label: root.flavourLabel(flavour.name)
    }))

    readonly property var modeOptions: root.availableModes.map(mode => ({
        value: mode,
        label: mode === "light" ? "Light" : "Dark"
    }))

    readonly property bool dynamicScheme: (Config.appearance.schemeName || "dynamic") === "dynamic"

    readonly property var schemeStyles: [
        { value: "scheme-tonal-spot", label: "Tonal Spot" },
        { value: "scheme-vibrant", label: "Vibrant" },
        { value: "scheme-expressive", label: "Expressive" },
        { value: "scheme-fidelity", label: "Fidelity" },
        { value: "scheme-content", label: "Content" },
        { value: "scheme-neutral", label: "Neutral" },
        { value: "scheme-monochrome", label: "Monochrome" },
        { value: "scheme-rainbow", label: "Rainbow" },
        { value: "scheme-fruit-salad", label: "Fruit Salad" },
        { value: "scheme-smart", label: "Smart" }
    ]

    title: "Theme"
    subtitle: "Colour scheme, flavour, mode and dynamic palette style, applied live by the isleap CLI scheme engine."

    function schemeLabel(name: string): string {
        const labels = {
            caelestia: "Caelestia",
            catppuccin: "Catppuccin",
            darkgreen: "Dark Green",
            dracula: "Dracula",
            everblush: "Everblush",
            everforest: "Everforest",
            gruvbox: "Gruvbox",
            nord: "Nord",
            oldworld: "Old World",
            onedark: "One Dark",
            rosepine: "Rosé Pine",
            shadotheme: "Shadotheme",
            solarized: "Solarized",
            tokyonight: "Tokyo Night",
            dynamic: "Dynamic (wallpaper)"
        };
        return labels[name] || String(name || "").replace(/(^|[-_])(\w)/g, (match, sep, char) => (sep ? " " : "") + char.toUpperCase());
    }

    function flavourLabel(name: string): string {
        const labels = {
            default: "Default",
            hard: "Hard",
            medium: "Medium",
            soft: "Soft",
            frappe: "Frappé",
            latte: "Latte",
            macchiato: "Macchiato",
            mocha: "Mocha",
            dawn: "Dawn",
            main: "Main",
            moon: "Moon"
        };
        return labels[name] || String(name || "").replace(/(^|[-_])(\w)/g, (match, sep, char) => (sep ? " " : "") + char.toUpperCase());
    }

    function findScheme(name: string): var {
        const entries = root.schemeEntries;
        for (let i = 0; i < entries.length; i++) {
            if (entries[i].name === name)
                return entries[i];
        }
        return entries.length > 0 ? entries[0] : null;
    }

    function findFlavour(scheme, name: string): var {
        const flavours = scheme && scheme.flavours ? scheme.flavours : [];
        for (let i = 0; i < flavours.length; i++) {
            if (flavours[i].name === name)
                return flavours[i];
        }
        return flavours.length > 0 ? flavours[0] : null;
    }

    function preferredMode(modes, current: string): string {
        if (modes.indexOf(current) !== -1)
            return current;
        if (modes.indexOf("dark") !== -1)
            return "dark";
        return modes.length > 0 ? modes[0] : "dark";
    }

    function selectScheme(name: string): void {
        const scheme = root.findScheme(name);
        if (!scheme)
            return;
        const flavour = root.findFlavour(scheme, Config.appearance.schemeFlavour || "");
        const modes = flavour && Array.isArray(flavour.modes) ? flavour.modes : ["dark"];
        Config.appearance.schemeName = scheme.name;
        Config.appearance.schemeFlavour = flavour ? flavour.name : "default";
        Config.appearance.mode = root.preferredMode(modes, Config.appearance.mode);
    }

    function selectFlavour(name: string): void {
        const flavour = root.findFlavour(root.activeScheme, name);
        if (!flavour)
            return;
        const modes = Array.isArray(flavour.modes) ? flavour.modes : ["dark"];
        Config.appearance.schemeFlavour = flavour.name;
        Config.appearance.mode = root.preferredMode(modes, Config.appearance.mode);
    }

    function normalizeSelection(): void {
        if (!root.catalogLoaded)
            return;
        const scheme = root.findScheme(Config.appearance.schemeName || "dynamic");
        if (!scheme)
            return;
        const flavour = root.findFlavour(scheme, Config.appearance.schemeFlavour || "");
        const modes = flavour && Array.isArray(flavour.modes) ? flavour.modes : ["dark"];
        if (Config.appearance.schemeName !== scheme.name)
            Config.appearance.schemeName = scheme.name;
        if (flavour && Config.appearance.schemeFlavour !== flavour.name)
            Config.appearance.schemeFlavour = flavour.name;
        if (modes.indexOf(Config.appearance.mode) === -1)
            Config.appearance.mode = root.preferredMode(modes, Config.appearance.mode);
    }

    Component.onCompleted: {
        if (!catalogProc.running)
            catalogProc.running = true;
    }

    Process {
        id: catalogProc

        command: [root.cliPath, "scheme", "catalog"]
        property string output: ""

        stdout: StdioCollector {
            onStreamFinished: catalogProc.output = String(this.text || "")
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                return;
            try {
                const data = JSON.parse(catalogProc.output);
                if (data && Array.isArray(data.schemes) && data.schemes.length > 0) {
                    root.catalog = data;
                    root.catalogLoaded = true;
                    root.normalizeSelection();
                }
            } catch (error) {
                console.warn("SchemeCard: could not parse scheme catalog: " + error);
            }
        }
    }

    SettingRow {
        Layout.fillWidth: true
        label: "Scheme"
        description: "Dynamic derives its palette from the current wallpaper; named presets ship fixed colours from the CLI."

        SettingDropdown {
            implicitWidth: 232
            options: root.schemeOptions
            current: Config.appearance.schemeName
            onSelected: value => root.selectScheme(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        label: "Flavour"
        description: "Variant of the selected scheme. Options depend on the scheme."

        SettingDropdown {
            implicitWidth: 232
            options: root.flavourOptions
            current: Config.appearance.schemeFlavour
            onSelected: value => root.selectFlavour(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        label: "Mode"
        description: root.dynamicScheme
            ? "Dark or light palette generated from the wallpaper."
            : "Only the modes shipped by this scheme and flavour are available."

        Segmented {
            segmentWidth: 88
            options: root.modeOptions
            value: Config.appearance.mode
            onSelected: value => Config.appearance.mode = value
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.dynamicScheme
        spacing: 8

        Text {
            Layout.fillWidth: true
            text: "Dynamic style"
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.body
        }

        Text {
            Layout.fillWidth: true
            text: "Matugen palette variant used when Scheme is Dynamic. Smart picks mode and style from the wallpaper."
            color: Colors.on_surface_variant
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.caption
            wrapMode: Text.WordWrap
        }

        Flow {
            Layout.fillWidth: true
            Layout.topMargin: 2
            spacing: 8

            Repeater {
                model: root.schemeStyles

                delegate: Chip {
                    required property var modelData
                    label: modelData.label
                    selected: Config.appearance.schemeType === modelData.value
                    onClicked: Config.appearance.schemeType = modelData.value
                }
            }
        }
    }

    SettingRow {
        Layout.fillWidth: true
        visible: root.dynamicScheme
        label: "Contrast"
        description: "Boost or soften colour separation for the dynamic palette (-1 to 1)."

        SettingsSlider {
            minimum: -1
            maximum: 1
            step: 0.05
            decimals: 2
            signedValue: true
            value: Config.appearance.contrast
            sliderWidth: 200
            onMoved: value => Config.appearance.contrast = value
        }
    }

    Text {
        Layout.fillWidth: true
        visible: !root.dynamicScheme
        text: "Named schemes use their fixed palette. Dynamic style and contrast apply only to the Dynamic scheme."
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.caption
        wrapMode: Text.WordWrap
    }
}
