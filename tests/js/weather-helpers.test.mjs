import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const W = loadQmlLibrary(path.join(dir, "WeatherHelpers.js"), ["resolveLocation", "applyUnit", "parseHourly",
    "geocodeAction", "cacheMatchesLocation", "buildForecastUrl"]);

test("geocodeAction distinguishes config city from services override", () => {
    assert.equal(W.geocodeAction("", "city", "London", "London"), "config");
    assert.equal(W.geocodeAction("Vienna", "city", "Vienna", "Vienna"), "override");
    assert.equal(W.geocodeAction("   ", "city", "London", "London"), "config");
});

test("cacheMatchesLocation requires matching provenance and coordinates", () => {
    assert.equal(W.cacheMatchesLocation({ schema: 4, locationKind: "ip", coords: { lat: 1, lon: 2 } }, "ip", "", null, null), true);
    assert.equal(W.cacheMatchesLocation({ schema: 4, locationKind: "city", coords: { lat: 1, lon: 2 } }, "ip", "", null, null), false);
    assert.equal(W.cacheMatchesLocation({ schema: 4, locationKind: "ip" }, "ip", "", null, null), false);
    assert.equal(W.cacheMatchesLocation({ schema: 3, locationKind: "ip", coords: { lat: 1, lon: 2 } }, "ip", "", null, null), false);
    assert.equal(W.cacheMatchesLocation({ schema: 4, locationKind: "coords", coords: { lat: 51.5, lon: -0.12 } }, "coords", "", 51.5, -0.12), true);
    assert.equal(W.cacheMatchesLocation({ schema: 4, locationKind: "coords", coords: { lat: 48.2, lon: 16.37 } }, "coords", "", 51.5, -0.12), false);
    assert.equal(W.cacheMatchesLocation({ schema: 4, locationKind: "city", locationName: "London", coords: { lat: 1, lon: 2 } }, "city", "London", null, null), true);
    assert.equal(W.cacheMatchesLocation({ schema: 4, locationKind: "city", locationName: "Paris", coords: { lat: 1, lon: 2 } }, "city", "London", null, null), false);
    assert.equal(W.cacheMatchesLocation({ schema: 4, locationKind: "coords", coords: { lat: 51.5, lon: -0.12 } }, "city", "London", null, null), false);
});

test("buildForecastUrl adds hourly and only fahrenheit units", () => {
    const celsius = W.buildForecastUrl(51.5, -0.12, "celsius");
    assert.ok(celsius.includes("hourly=temperature_2m,weather_code"));
    assert.ok(!celsius.includes("temperature_unit=fahrenheit"));
    const fahrenheit = W.buildForecastUrl(51.5, -0.12, "fahrenheit");
    assert.ok(fahrenheit.includes("&temperature_unit=fahrenheit&wind_speed_unit=mph"));
});

test("resolveLocation precedence", () => {
    assert.deepEqual(W.resolveLocation("", "London", null, null), { kind: "city", city: "London" });
    assert.deepEqual(W.resolveLocation("", "", 51.5, -0.12), { kind: "coords", lat: 51.5, lon: -0.12 });
    assert.deepEqual(W.resolveLocation("48.2, 16.37", "", null, null), { kind: "coords", lat: 48.2, lon: 16.37 });
    assert.deepEqual(W.resolveLocation("Vienna", "", 48, 16), { kind: "city", city: "Vienna" });
    assert.deepEqual(W.resolveLocation("", "", null, null), { kind: "ip" });
});

test("applyUnit converts to kelvin and passes other units through", () => {
    const parsed = { current: { temp: 20, feelsLike: 19 }, daily: [{ high: 25, low: 10 }] };
    const same = W.applyUnit(parsed, "celsius");
    assert.equal(same.current.temp, 20);
    const k = W.applyUnit(parsed, "kelvin");
    assert.equal(k.current.temp, 293.15);
    assert.equal(k.current.feelsLike, 292.15);
    assert.equal(k.daily[0].high, 298.15);
    assert.equal(parsed.current.temp, 20);
});

test("parseHourly maps time/temp/code with optional kelvin offset", () => {
    const data = { hourly: { time: ["2026-12-17T10:00", "2026-12-17T11:00"], temperature_2m: [3.2, 4.5], weather_code: [1, 3] } };
    const h = W.parseHourly(data, 0);
    assert.equal(h.length, 2);
    assert.deepEqual(h[0], { time: "2026-12-17T10:00", temp: 3.2, code: 1 });
    const k = W.parseHourly(data, 273.15);
    assert.ok(Math.abs(k[0].temp - 276.35) < 1e-9);
});
