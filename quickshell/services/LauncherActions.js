.pragma library

function defaultActions(runner) {
    const r = runner === undefined || runner === null ? "" : String(runner);
    return [
        { id: "default:calc", enabled: true, name: "Calculator", icon: "calculate",
          description: "Do simple maths equations (powered by Qalc)",
          command: ["autocomplete", "calc"], dangerous: false },
        { id: "default:scheme", enabled: true, name: "Scheme", icon: "palette",
          description: "Change the current colour scheme",
          command: ["autocomplete", "scheme"], dangerous: false },
        { id: "default:wallpaper", enabled: true, name: "Wallpaper", icon: "image",
          description: "Change the current wallpaper",
          command: ["autocomplete", "wallpaper"], dangerous: false },
        { id: "default:variant", enabled: true, name: "Variant", icon: "colors",
          description: "Change the current scheme variant",
          command: ["autocomplete", "variant"], dangerous: false },
        { id: "default:random", enabled: true, name: "Random", icon: "casino",
          description: "Switch to a random wallpaper",
          command: [r, "wallpaper", "-r"], dangerous: false },
        { id: "default:light", enabled: true, name: "Light", icon: "light_mode",
          description: "Change the scheme to light mode",
          command: ["setMode", "light"], dangerous: false },
        { id: "default:dark", enabled: true, name: "Dark", icon: "dark_mode",
          description: "Change the scheme to dark mode",
          command: ["setMode", "dark"], dangerous: false },
        { id: "default:shutdown", enabled: true, name: "Shutdown", icon: "power_settings_new",
          description: "Shutdown the system",
          command: ["poweroff"], dangerous: true },
        { id: "default:reboot", enabled: true, name: "Reboot", icon: "cached",
          description: "Reboot the system",
          command: ["reboot"], dangerous: true },
        { id: "default:logout", enabled: true, name: "Logout", icon: "exit_to_app",
          description: "Log out of the current session",
          command: ["logout"], dangerous: true },
        { id: "default:lock", enabled: true, name: "Lock", icon: "lock",
          description: "Lock the current session",
          command: [r, "lock"], dangerous: false },
        { id: "default:sleep", enabled: true, name: "Sleep", icon: "bedtime",
          description: "Suspend then hibernate",
          command: ["suspendThenHibernate"], dangerous: false },
        { id: "default:settings", enabled: true, name: "Settings", icon: "settings",
          description: "Configure the shell",
          command: [r, "shell", "settings", "open"], dangerous: false },
        { id: "isleap:controlcenter", enabled: true, name: "Control Center", icon: "tune",
          description: "Toggle the control center drawer",
          command: ["qs", "ipc", "call", "drawers", "toggle", "controlcenter"],
          dangerous: false },
        { id: "isleap:files", enabled: true, name: "Files", icon: "folder",
          description: "Open a new file manager window",
          command: ["qs", "ipc", "call", "files", "launch"], dangerous: false },
        { id: "isleap:reload-hyprland", enabled: true, name: "Reload Hyprland",
          icon: "refresh", description: "Reload the Hyprland configuration",
          command: ["hyprctl", "reload"], dangerous: false }
    ];
}

function normalizeActions(configActions, enableDangerous, runner) {
    let source;
    if (Array.isArray(configActions) && configActions.length > 0) {
        source = configActions.map((entry, index) => {
            const e = entry && typeof entry === "object" ? entry : {};
            const cmd = Array.isArray(e.command)
                ? e.command.map(v => String(v))
                : (e.command !== undefined && e.command !== null && e.command !== ""
                    ? [String(e.command)]
                    : []);
            return {
                id: "custom:" + index,
                enabled: e.enabled !== false,
                name: e.name !== undefined && e.name !== null && String(e.name).trim() !== ""
                    ? String(e.name)
                    : "Unnamed",
                icon: e.icon !== undefined && e.icon !== null && String(e.icon).trim() !== ""
                    ? String(e.icon)
                    : "help_outline",
                description: e.description !== undefined && e.description !== null
                    ? String(e.description)
                    : "",
                command: cmd,
                dangerous: !!e.dangerous
            };
        });
    } else {
        source = defaultActions(runner);
    }
    return source.filter(a => a.enabled !== false && (enableDangerous || !a.dangerous));
}

function actionQueryText(action) {
    const a = action || {};
    const parts = [];
    if (a.name !== undefined && a.name !== null && String(a.name).trim() !== "")
        parts.push(String(a.name));
    if (a.description !== undefined && a.description !== null && String(a.description).trim() !== "")
        parts.push(String(a.description));
    if (Array.isArray(a.command)) {
        for (let i = 0; i < a.command.length; i++) {
            const part = a.command[i];
            if (part !== undefined && part !== null && String(part).trim() !== "")
                parts.push(String(part));
        }
    }
    return parts.join(" ");
}

function actionMode(command) {
    if (!Array.isArray(command) || command.length === 0)
        return { type: "none" };
    const head = String(command[0]);
    const arg = command.length > 1 ? String(command[1]) : "";
    if (head === "autocomplete") {
        if (["calc", "scheme", "variant", "wallpaper"].indexOf(arg) >= 0)
            return { type: "autocomplete", sub: arg };
        return { type: "none" };
    }
    if (head === "setMode") {
        if (arg === "light" || arg === "dark")
            return { type: "setMode", mode: arg };
        return { type: "none" };
    }
    return { type: "exec" };
}

function autocompleteText(actionPrefix, sub) {
    if (["calc", "scheme", "variant", "wallpaper"].indexOf(sub) < 0)
        return "";
    const p = actionPrefix === undefined || actionPrefix === null ? "" : String(actionPrefix);
    return p + sub + " ";
}
