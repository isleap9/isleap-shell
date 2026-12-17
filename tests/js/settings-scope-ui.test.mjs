import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

const selectorRel = "quickshell/modules/settings/ScopeSelector.qml";
const bannerRel = "quickshell/modules/settings/ScopeErrorBanner.qml";
const badgeRel = "quickshell/modules/settings/ScopeOverrideBadge.qml";
const rowRel = "quickshell/components/SettingRow.qml";

function read(rel) {
    return fs.readFileSync(path.join(root, rel), "utf8");
}

function lineCount(src) {
    return src.endsWith("\n") ? src.slice(0, -1).split("\n").length : src.split("\n").length;
}

function propertyExpr(src, name) {
    const re = new RegExp(`^[ \\t]*(?:readonly\\s+)?property\\s+[\\w<>]+\\s+${name}\\s*:`, "m");
    const match = re.exec(src);
    assert.ok(match, `missing property ${name}`);
    const start = match.index + match[0].length;
    const rest = src.slice(start);
    const firstLine = rest.split("\n")[0].trim();
    if (firstLine.startsWith("{"))
        return firstLine;
    return firstLine;
}

test("scope UI component files exist, import qs.services and qs.config and stay within 300 lines", () => {
    for (const rel of [selectorRel, bannerRel, badgeRel, rowRel]) {
        const src = read(rel);
        assert.match(src, /^import QtQuick\s*$/m, `${rel}: missing QtQuick import`);
        assert.match(src, /^import qs\.services\s*$/m, `${rel}: missing qs.services import`);
        assert.match(src, /^import qs\.config\s*$/m, `${rel}: missing qs.config import`);
        assert.ok(lineCount(src) <= 300, `${rel}: ${lineCount(src)} lines`);
    }
});

test("ScopeSelector is a pill dropdown over SettingsScope screens with Global and reset-monitor action", () => {
    const src = read(selectorRel);
    assert.match(src, /^import qs\.components\s*$/m);
    assert.match(src, /import QtQuick\.Layouts/);
    assert.match(src, /signal\s+resetMonitorRequested\b/);
    assert.match(src, /implicitWidth\s*:/);
    assert.match(src, /implicitHeight\s*:/);

    // Reads scope state and drives selection through the SettingsScope API.
    assert.match(src, /SettingsScope\.screens/);
    assert.match(src, /SettingsScope\.screen\b/);
    assert.match(src, /SettingsScope\.isScreen/);
    assert.match(src, /SettingsScope\.select\(/);

    // Pill visuals: StyledRect, MaterialIcon, StateLayer, MouseArea, tokens.
    assert.match(src, /StyledRect\s*\{/);
    assert.match(src, /MaterialIcon\s*\{/);
    assert.match(src, /StateLayer\s*\{/);
    assert.match(src, /MouseArea\s*\{/);
    assert.match(src, /Colors\.surface_container_high/);
    assert.match(src, /color:\s*Colors\.on_surface/);
    assert.match(src, /radius:\s*[^;\n]*height\s*\/\s*2/);
    assert.match(src, /"public"/);
    assert.match(src, /"monitor"/);
    assert.match(src, /expand_more/);

    // Menu lists Global plus screens and checks the active scope.
    assert.match(src, /"Global"/);
    assert.match(src, /"check"/);
    assert.match(src, /modelData\.name\)?\s*===\s*String\(SettingsScope\.screen\)/);
    assert.match(src, /root\.pick\(|SettingsScope\.select\(/);

    // Reset-monitor action only in screen scope, emitting and applying reset.
    assert.match(src, /Reset monitor overrides/);
    assert.match(src, /SettingsScope\.resetMonitor\(\)/);
    assert.match(src, /resetMonitorRequested\s*\(\)|emit\s+resetMonitorRequested/);

    // Closing on selection/outside click.
    assert.match(src, /onPressed:\s*root\.open\s*=\s*false|root\.open\s*=\s*false/);
    assert.match(src, /SettingsScope\.select/);
});

test("ScopeErrorBanner binds scope error state with error-container tokens and overlay path hint", () => {
    const src = read(bannerRel);
    assert.match(src, /SettingsScope\.isScreen\s*&&\s*SettingsScope\.error\.length\s*>\s*0/);
    assert.match(src, /SettingsScope\.error\b/);
    assert.match(src, /SettingsScope\.screen\b/);

    assert.match(src, /Colors\.error_container/);
    assert.match(src, /Colors\.on_error_container/);
    assert.match(src, /"warning"/);
    assert.match(src, /Monitor overrides could not be loaded/);
    assert.match(src, /~\/\.config\/isleap-shell\/monitors\//);
    assert.match(src, /config\.json or tokens\.json/);
    assert.match(src, /StyledRect\s*\{/);
    assert.match(src, /MaterialIcon\s*\{/);
    assert.match(src, /Appearance\.forScreen\(/);
});

test("ScopeOverrideBadge exposes scope props, hides when unmanaged and resets via SettingsScope", () => {
    const src = read(badgeRel);
    assert.match(src, /property\s+string\s+scopeKind\s*:\s*"config"/);
    assert.match(src, /property\s+string\s+scopePath\s*:\s*""/);
    assert.match(src, /SettingsScope\.isOverridden\(root\.scopeKind,\s*root\.scopePath\)/);
    assert.match(src, /SettingsScope\.resetOverride\(root\.scopeKind,\s*root\.scopePath\)/);

    const overridden = propertyExpr(src, "overridden");
    assert.match(overridden, /root\.scopePath\.length\s*>\s*0/);
    assert.match(overridden, /SettingsScope\.isOverridden/);
    assert.match(src, /visible:\s*root\.overridden/);

    assert.match(src, /Colors\.primary/);
    assert.match(src, /"restart_alt"|"undo"/);
    assert.match(src, /StateLayer\s*\{/);
    assert.match(src, /MaterialIcon\s*\{/);
    assert.match(src, /width:\s*28/);
    assert.match(src, /height:\s*28/);
});

test("SettingRow adds scope props, computed lock/override state and ScopeOverrideBadge", () => {
    const src = read(rowRel);

    // Existing label/description/icon/control slot behavior is preserved.
    assert.match(src, /property\s+string\s+label\s*:\s*""/);
    assert.match(src, /property\s+string\s+description\s*:\s*""/);
    assert.match(src, /property\s+string\s+icon\s*:\s*""/);
    assert.match(src, /default\s+property\s+alias\s+control:\s*controlLayout\.data/);
    assert.match(src, /import qs\.modules\.settings/);

    assert.match(src, /property\s+string\s+scopePath\s*:\s*""/);
    assert.match(src, /property\s+string\s+scopeKind\s*:\s*"config"/);

    const managed = propertyExpr(src, "scopeManaged");
    assert.match(managed, /root\.scopePath\.length\s*>\s*0/);

    const locked = propertyExpr(src, "scopeLocked");
    assert.match(locked, /root\.scopePath\.length\s*>\s*0/);
    assert.match(locked, /SettingsScope\.isScreen/);
    assert.match(locked, /SettingsScope\.isGlobalOnly\(root\.scopeKind,\s*root\.scopePath\)/);

    const overridden = propertyExpr(src, "scopeOverridden");
    assert.match(overridden, /root\.scopePath\.length\s*>\s*0/);
    assert.match(overridden, /SettingsScope\.isOverridden\(root\.scopeKind,\s*root\.scopePath\)/);

    const blocked = propertyExpr(src, "scopeBlocked");
    assert.match(blocked, /root\.scopeManaged/);
    assert.match(blocked, /root\.scopeLocked/);
    assert.match(blocked, /SettingsScope\.readOnly/);

    // Rows without scopePath are not hard-disabled.
    assert.match(src, /enabled:\s*!root\.scopeBlocked/);
    assert.doesNotMatch(src, /enabled:\s*false/);

    // Locked badge and reuse of ScopeOverrideBadge in the control slot.
    assert.match(src, /"Global only"/);
    assert.match(src, /Colors\.surface_container_highest/);
    assert.match(src, /Colors\.on_surface_variant/);
    assert.match(src, /ScopeOverrideBadge\s*\{/);
    assert.match(src, /scopeKind:\s*root\.scopeKind/);
    assert.match(src, /scopePath:\s*root\.scopePath/);
});
