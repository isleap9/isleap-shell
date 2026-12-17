import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const U = loadQmlLibrary(path.join(dir, "Units.js"),
    ["resolveWeatherUnit", "toTemperature", "formatTemp", "formatData", "formatSpeed", "resolveTwelveHour", "formatClockTime"]);

test("resolveWeatherUnit maps auto via legacy unit and keeps explicit units", () => {
    assert.equal(U.resolveWeatherUnit("auto", "metric"), "celsius");
    assert.equal(U.resolveWeatherUnit("auto", "imperial"), "fahrenheit");
    assert.equal(U.resolveWeatherUnit("kelvin", "metric"), "kelvin");
    assert.equal(U.resolveWeatherUnit("bogus", "metric"), "celsius");
});

test("toTemperature converts from celsius", () => {
    assert.equal(U.toTemperature(0, "fahrenheit"), 32);
    assert.equal(U.toTemperature(100, "celsius"), 100);
    assert.equal(U.toTemperature(0, "kelvin"), 273.15);
});

test("formatTemp formats converted temperatures", () => {
    assert.equal(U.formatTemp(20, "celsius"), "20°C");
    assert.equal(U.formatTemp(20, "fahrenheit"), "68°F");
    assert.equal(U.formatTemp(0, "kelvin"), "273 K");
    assert.equal(U.formatTemp(20, "celsius", true), "20°");
});

test("formatData and formatSpeed use binary/decimal suffixes", () => {
    assert.equal(U.formatData(512, false), "512 B");
    assert.equal(U.formatData(1536, false), "1.5 KiB");
    assert.equal(U.formatData(1536, true), "1.5 KB");
    assert.equal(U.formatData(2147483648, false), "2.0 GiB");
    assert.equal(U.formatSpeed(1536, false), "1.5 KiB/s");
});

test("resolveTwelveHour honours explicit and auto", () => {
    assert.equal(U.resolveTwelveHour("auto", true), true);
    assert.equal(U.resolveTwelveHour("auto", false), false);
    assert.equal(U.resolveTwelveHour("twelveHour", false), true);
    assert.equal(U.resolveTwelveHour("twentyFourHour", true), false);
});

test("formatClockTime", () => {
    assert.equal(U.formatClockTime(new Date(2026, 0, 1, 14, 5), false), "14:05");
    assert.equal(U.formatClockTime(new Date(2026, 0, 1, 14, 5), true), "2:05 PM");
    assert.equal(U.formatClockTime(new Date(2026, 0, 1, 0, 7), true), "12:07 AM");
});
