import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const N = loadQmlLibrary(path.join(dir, "NmcliParse.js"), ["splitTerse", "parseDevices", "parseWifiList",
    "parseSavedConnections", "parseDeviceShowBlocks", "extractDetails", "detectPasswordRequired", "parseRadio",
    "formatLinkSpeed", "securityRequiresPassword"]);

test("splitTerse honours escaped colons and backslashes", () => {
    assert.deepEqual(Array.from(N.splitTerse("My\\:Net:70:WPA2:yes")), ["My:Net", "70", "WPA2", "yes"]);
    assert.deepEqual(Array.from(N.splitTerse("a\\\\b:c")), ["a\\b", "c"]);
});

test("parseDevices reads terse device rows", () => {
    const rows = N.parseDevices("enp6s0:ethernet:connected:Wired connection 1\nlo:loopback:connected (externally):lo\n");
    assert.deepEqual(rows[0], { device: "enp6s0", type: "ethernet", state: "connected", connection: "Wired connection 1" });
    assert.equal(rows[1].state, "connected (externally)");
});

test("parseWifiList parses rows and skips empty SSIDs", () => {
    const rows = N.parseWifiList("HomeNet:72:WPA1 WPA2:yes\nCafe Guest:40:--:no\n:30:WPA2:no\n");
    assert.deepEqual(rows, [
        { ssid: "HomeNet", signal: 72, security: "WPA1 WPA2", active: true },
        { ssid: "Cafe Guest", signal: 40, security: "--", active: false }
    ]);
});

test("parseSavedConnections", () => {
    const rows = N.parseSavedConnections("Wired connection 1:802-3-ethernet\nHome:802-11-wireless\n");
    assert.deepEqual(rows, [{ name: "Wired connection 1", type: "802-3-ethernet" }, { name: "Home", type: "802-11-wireless" }]);
});

test("device show blocks and details", () => {
    const show = "GENERAL.DEVICE:                         enp6s0\nGENERAL.TYPE:                           ethernet\nGENERAL.HWADDR:                         04:42:1A:27:E6:40\nGENERAL.STATE:                          100 (connected)\nGENERAL.CONNECTION:                     Wired connection 1\nIP4.ADDRESS[1]:                         192.168.1.11/24\nIP4.GATEWAY:                            192.168.1.1\nIP4.DNS[1]:                             192.168.1.1\nIP6.ADDRESS[1]:                         fe80::6c7c:c3ad:5c84:4e7d/64\nIP6.GATEWAY:                            --\n";
    const blocks = N.parseDeviceShowBlocks(show);
    assert.equal(blocks.length, 1);
    const d = N.extractDetails(blocks[0]);
    assert.equal(d.device, "enp6s0");
    assert.equal(d.mac, "04:42:1A:27:E6:40");
    assert.deepEqual(Array.from(d.ipv4), ["192.168.1.11/24"]);
    assert.equal(d.gateway4, "192.168.1.1");
    assert.deepEqual(Array.from(d.dns4), ["192.168.1.1"]);
    assert.deepEqual(Array.from(d.ipv6), ["fe80::6c7c:c3ad:5c84:4e7d/64"]);
    assert.equal(d.gateway6, "");
});

test("detectPasswordRequired avoids success false positives", () => {
    assert.equal(N.detectPasswordRequired("Error: Connection activation failed: (7) Secrets were required, but not provided."), true);
    assert.equal(N.detectPasswordRequired("Error: Connection activation failed: No secrets provided"), true);
    assert.equal(N.detectPasswordRequired("Error: Connection 'X' is not available on device wlan0 because device is not ready"), false);
    assert.equal(N.detectPasswordRequired("Connection successfully activated (D-Bus active path: /org/...)"), false);
    assert.equal(N.detectPasswordRequired(""), false);
});

test("radio, link speed and security helpers", () => {
    assert.equal(N.parseRadio("enabled"), true);
    assert.equal(N.parseRadio("disabled"), false);
    assert.equal(N.formatLinkSpeed("1000"), "1 Gbps");
    assert.equal(N.formatLinkSpeed("100"), "100 Mbps");
    assert.equal(N.formatLinkSpeed("2500"), "2.5 Gbps");
    assert.equal(N.formatLinkSpeed("10000"), "10 Gbps");
    assert.equal(N.formatLinkSpeed(""), "");
    assert.equal(N.securityRequiresPassword("WPA1 WPA2"), true);
    assert.equal(N.securityRequiresPassword("WPA3"), true);
    assert.equal(N.securityRequiresPassword("--"), false);
    assert.equal(N.securityRequiresPassword(""), false);
    assert.equal(N.securityRequiresPassword("OWE"), false);
});
