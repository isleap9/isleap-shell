.pragma library

// Built-in VPN provider adapters and status parsers (wireguard, warp,
// netbird, tailscale) plus a generic fallback for user-defined providers.

function baseStatus() {
    return { connected: false, state: "disconnected", reason: "", authUrl: "", server: "" };
}

function adapterFor(name) {
    if (name === "wireguard")
        return {
            displayName: "",
            interface: "",
            connectCmd: iface => ["pkexec", "wg-quick", "up", iface],
            disconnectCmd: iface => ["pkexec", "wg-quick", "down", iface],
            statusCmd: null,
            service: "",
            registerCmd: null,
            serverCmd: null,
            parse: null,
            parseServer: null,
            connectHint: error => (error.includes("Unknown device type") || error.includes("Protocol not supported"))
                ? "WireGuard module not loaded. Run: sudo modprobe wireguard"
                : ""
        };
    if (name === "warp")
        return {
            displayName: "Warp",
            interface: "CloudflareWARP",
            connectCmd: ["warp-cli", "connect"],
            disconnectCmd: ["warp-cli", "disconnect"],
            statusCmd: ["warp-cli", "status"],
            service: "warp-svc",
            registerCmd: ["warp-cli", "registration", "new"],
            serverCmd: ["warp-cli", "tunnel", "stats"],
            parse: parseWarpStatus,
            parseServer: parseWarpServer,
            connectHint: null
        };
    if (name === "netbird")
        return {
            displayName: "NetBird",
            interface: "wt0",
            connectCmd: ["netbird", "up", "--no-browser"],
            disconnectCmd: ["netbird", "down"],
            statusCmd: ["netbird", "status", "--json"],
            service: "netbird",
            registerCmd: null,
            serverCmd: null,
            parse: parseNetBirdStatus,
            parseServer: null,
            connectHint: null
        };
    if (name === "tailscale")
        return {
            displayName: "Tailscale",
            interface: "tailscale0",
            connectCmd: ["tailscale", "up"],
            disconnectCmd: ["tailscale", "down"],
            statusCmd: ["tailscale", "status", "--json"],
            service: "tailscaled",
            registerCmd: null,
            serverCmd: null,
            parse: parseTailscaleStatus,
            parseServer: null,
            connectHint: error => (error.includes("Access denied") || error.includes("checkprefs access denied"))
                ? "Permission denied. Run in terminal: sudo tailscale set --operator=$USER"
                : ""
        };
    return null;
}

function asArray(value, fallback) {
    if (Array.isArray(value) && value.length > 0)
        return value.slice();
    if (typeof value === "string" && value.trim().length > 0)
        return value.trim().split(/\s+/);
    return (fallback || []).slice();
}

function resolveProvider(entry) {
    const data = entry || {};
    const name = String(data.name || "").trim() || "custom";
    const adapter = adapterFor(name);
    const adapterIface = adapter && typeof adapter.interface === "string" ? adapter.interface : "";
    const iface = String(data.interface || adapterIface || name);
    const connectBase = adapter
        ? (typeof adapter.connectCmd === "function" ? adapter.connectCmd(iface) : adapter.connectCmd)
        : [name, "up"];
    const disconnectBase = adapter
        ? (typeof adapter.disconnectCmd === "function" ? adapter.disconnectCmd(iface) : adapter.disconnectCmd)
        : [name, "down"];
    return {
        id: String(data.id || name),
        name: name,
        displayName: String(data.displayName || (adapter ? adapter.displayName : "") || name),
        interface: iface,
        connectCmd: asArray(data.connectCmd, connectBase),
        disconnectCmd: asArray(data.disconnectCmd, disconnectBase),
        statusCmd: adapter && adapter.statusCmd ? adapter.statusCmd.slice() : null,
        service: adapter ? adapter.service || "" : "",
        registerCmd: adapter && adapter.registerCmd ? adapter.registerCmd.slice() : null,
        serverCmd: adapter && adapter.serverCmd ? adapter.serverCmd.slice() : null,
        parse: adapter && adapter.parse ? adapter.parse : null,
        parseServer: adapter && adapter.parseServer ? adapter.parseServer : null,
        connectHint: adapter && adapter.connectHint ? adapter.connectHint : null
    };
}

function parseTailscaleStatus(output) {
    const status = baseStatus();
    const text = String(output || "");
    if (text.trim().length === 0)
        return status;
    if (text.includes("Logged out") || text.includes("Stopped") || text.includes("not running"))
        return status;
    try {
        const data = JSON.parse(text);
        const state = String(data.BackendState || "");
        if (state === "Running") {
            status.connected = true;
            status.state = "connected";
            const peers = data.Peer || {};
            for (const key of Object.keys(peers)) {
                const peer = peers[key];
                if (peer && peer.ExitNode) {
                    status.server = String(peer.DNSName || peer.HostName || "").replace(/\.$/, "");
                    break;
                }
            }
        } else if (state === "Starting") {
            status.state = "connecting";
        } else if (state === "NeedsLogin" || state === "NeedsMachineAuth") {
            status.state = "needs-auth";
            status.reason = state === "NeedsLogin" ? "Login required" : "Machine authorisation required";
            status.authUrl = String(data.AuthURL || "");
        }
    } catch (error) {
        if (text.includes("error") || text.includes("Error") || text.includes("failed"))
            status.reason = "Tailscale may not be running";
        status.state = "disconnected";
    }
    return status;
}

function parseNetBirdStatus(output) {
    const status = baseStatus();
    try {
        const data = JSON.parse(String(output || ""));
        const management = data.management || {};
        const signal = data.signal || {};
        if (management.connected && signal.connected) {
            status.connected = true;
            status.state = "connected";
            const url = String(management.url || management.URL || "");
            status.server = url.replace(/^https?:\/\//, "").replace(/:\d+$/, "");
        } else if (management.error) {
            const error = String(management.error);
            if (error.includes("auth") || error.includes("login")) {
                status.state = "needs-auth";
                status.reason = "Authentication required";
            } else {
                status.reason = error;
            }
        }
    } catch (error) {
        status.state = "error";
        status.reason = "Failed to parse status";
    }
    return status;
}

function parseWarpStatus(output) {
    const status = baseStatus();
    const text = String(output || "");
    if (text.includes("Registration Missing") || text.includes("registration") || text.includes("register") || text.includes("Unable to connect")) {
        status.state = "needs-auth";
        status.reason = "WARP registration required";
    } else if (text.includes("Disconnected")) {
        status.state = "disconnected";
    } else if (text.includes("Connecting")) {
        status.state = "connecting";
    } else if (text.includes("Connected")) {
        status.connected = true;
        status.state = "connected";
    } else {
        status.state = "error";
        status.reason = "Unknown WARP status";
    }
    return status;
}

function parseInterfaceStatus(output, iface) {
    const status = baseStatus();
    const name = String(iface || "");
    if (name.length > 0 && String(output || "").includes(name + ":")) {
        status.connected = true;
        status.state = "connected";
    }
    return status;
}

function parseWarpServer(output) {
    const match = String(output || "").match(/Endpoint[^\d]*([\d.]+)/i);
    return match ? match[1] : "";
}

function extractAuthUrl(text) {
    const match = String(text || "").match(/https?:\/\/[^\s"'<>]+/);
    if (!match)
        return "";
    return match[0].replace(/[.,;:]+$/, "");
}

function normalizeStatus(next) {
    const incoming = next || {};
    return {
        connected: !!incoming.connected,
        state: String(incoming.state || (incoming.connected ? "connected" : "disconnected")),
        reason: String(incoming.reason || ""),
        authUrl: String(incoming.authUrl || ""),
        server: String(incoming.server || "")
    };
}

function statusToast(value, wasConnected, displayName) {
    const status = normalizeStatus(value);
    const name = String(displayName || "VPN");
    if (status.connected)
        return { title: "VPN connected", message: "Connected to " + name, icon: "vpn_key" };
    if (wasConnected)
        return { title: "VPN disconnected", message: "Disconnected from " + name, icon: "vpn_key_off" };
    if (status.state === "needs-auth")
        return { title: "VPN authentication required", message: name + ": " + (status.reason || "Login required"), icon: "vpn_lock" };
    if (status.state === "error")
        return { title: "VPN error", message: name + ": " + (status.reason || "Unknown error"), icon: "error" };
    return null;
}

function planProviderSwitch(providers, selectedId, nextId, active) {
    if (nextId === selectedId)
        return { changed: false, disconnectEndpoint: null, nextId: nextId };
    const current = Array.from(providers || []).find(provider => provider && provider.id === selectedId) ?? null;
    return {
        changed: true,
        disconnectEndpoint: active && current ? current : null,
        nextId: nextId
    };
}
