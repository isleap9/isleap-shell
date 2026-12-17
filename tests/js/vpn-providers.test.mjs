import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const V = loadQmlLibrary(path.join(dir, "VpnProviders.js"), ["resolveProvider", "parseTailscaleStatus",
    "parseNetBirdStatus", "parseWarpStatus", "parseInterfaceStatus", "parseWarpServer", "extractAuthUrl",
    "planProviderSwitch", "normalizeStatus", "statusToast"]);

test("planProviderSwitch disconnects the old provider before switching", () => {
    const providers = [{ id: "a", displayName: "A" }, { id: "b", displayName: "B" }];
    const active = V.planProviderSwitch(providers, "a", "b", true);
    assert.equal(active.changed, true);
    assert.equal(active.disconnectEndpoint.id, "a");
    assert.equal(active.nextId, "b");
    const idle = V.planProviderSwitch(providers, "a", "b", false);
    assert.equal(idle.disconnectEndpoint, null);
    assert.equal(V.planProviderSwitch(providers, "a", "a", true).changed, false);
});

test("normalizeStatus and statusToast describe transitions", () => {
    assert.deepEqual(V.normalizeStatus({ connected: true }), { connected: true, state: "connected", reason: "", authUrl: "", server: "" });
    assert.deepEqual(V.normalizeStatus(null), { connected: false, state: "disconnected", reason: "", authUrl: "", server: "" });
    assert.deepEqual(V.statusToast({ connected: true, state: "connected" }, false, "Tailscale"),
        { title: "VPN connected", message: "Connected to Tailscale", icon: "vpn_key" });
    assert.equal(V.statusToast({ connected: false, state: "disconnected" }, false, "X"), null);
    assert.deepEqual(V.statusToast({ connected: false, state: "disconnected" }, true, "X"),
        { title: "VPN disconnected", message: "Disconnected from X", icon: "vpn_key_off" });
    assert.equal(V.statusToast({ connected: false, state: "needs-auth", reason: "Login" }, false, "X").title, "VPN authentication required");
    assert.equal(V.statusToast({ connected: false, state: "error", reason: "Boom" }, false, "X").title, "VPN error");
});

test("resolveProvider merges adapter defaults and custom overrides", () => {
    const ts = V.resolveProvider({ id: "a", name: "tailscale" });
    assert.equal(ts.displayName, "Tailscale");
    assert.equal(ts.interface, "tailscale0");
    assert.deepEqual(Array.from(ts.connectCmd), ["tailscale", "up"]);
    assert.equal(ts.statusCmd ? ts.statusCmd[0] : null, "tailscale");
    const custom = V.resolveProvider({ id: "b", name: "tailscale", displayName: "Work", interface: "ts9", connectCmd: ["ts", "up"], disconnectCmd: ["ts", "down"] });
    assert.equal(custom.displayName, "Work");
    assert.equal(custom.interface, "ts9");
    assert.deepEqual(Array.from(custom.connectCmd), ["ts", "up"]);
    const unknown = V.resolveProvider({ id: "c", name: "myvpn" });
    assert.equal(unknown.displayName, "myvpn");
    assert.equal(unknown.interface, "myvpn");
    assert.deepEqual(Array.from(unknown.connectCmd), ["myvpn", "up"]);
    assert.deepEqual(Array.from(unknown.disconnectCmd), ["myvpn", "down"]);
    const wg = V.resolveProvider({ id: "d", name: "wireguard", interface: "wg0" });
    assert.deepEqual(Array.from(wg.connectCmd), ["pkexec", "wg-quick", "up", "wg0"]);
    assert.equal(wg.statusCmd, null);
});

test("tailscale status parsing", () => {
    const running = V.parseTailscaleStatus(JSON.stringify({ BackendState: "Running", Peer: { "nodekey:1": { ExitNode: true, DNSName: "exit.example.ts.net." } } }));
    assert.equal(running.connected, true);
    assert.equal(running.state, "connected");
    assert.equal(running.server, "exit.example.ts.net");
    const needs = V.parseTailscaleStatus(JSON.stringify({ BackendState: "NeedsLogin", AuthURL: "https://login.tailscale.com/a/xyz" }));
    assert.equal(needs.state, "needs-auth");
    assert.equal(needs.authUrl, "https://login.tailscale.com/a/xyz");
    assert.equal(V.parseTailscaleStatus("").state, "disconnected");
    assert.equal(V.parseTailscaleStatus("Tailscale is not running").state, "disconnected");
});

test("netbird status parsing", () => {
    const ok = V.parseNetBirdStatus(JSON.stringify({ management: { connected: true, url: "https://api.netbird.io:443" }, signal: { connected: true } }));
    assert.equal(ok.connected, true);
    assert.equal(ok.server, "api.netbird.io");
    const auth = V.parseNetBirdStatus(JSON.stringify({ management: { connected: false, error: "login required" }, signal: { connected: false } }));
    assert.equal(auth.state, "needs-auth");
    assert.equal(V.parseNetBirdStatus("not json").state, "error");
});

test("warp status parsing checks disconnected before connected", () => {
    assert.equal(V.parseWarpStatus("Status update: Disconnected").state, "disconnected");
    assert.equal(V.parseWarpStatus("Status update: Connected").connected, true);
    assert.equal(V.parseWarpStatus("Registration Missing").state, "needs-auth");
    assert.equal(V.parseWarpStatus("Connecting").state, "connecting");
    assert.equal(V.parseWarpStatus("weird").state, "error");
});

test("generic provider helpers", () => {
    assert.equal(V.parseInterfaceStatus("2: wg0: <POINTOPOINT> mtu 1420", "wg0").connected, true);
    assert.equal(V.parseInterfaceStatus("1: lo: <LOOPBACK>", "wg0").connected, false);
    assert.equal(V.parseWarpServer("Endpoint: 162.159.192.1:2408"), "162.159.192.1");
    assert.equal(V.extractAuthUrl("To authenticate, visit https://login.tailscale.com/a/abc123"), "https://login.tailscale.com/a/abc123");
    assert.equal(V.extractAuthUrl("no url here"), "");
});
