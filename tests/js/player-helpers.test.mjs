import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const P = loadQmlLibrary(path.join(dir, "PlayerHelpers.js"), ["resolveIdentity", "resolveArtUrl", "pickActivePlayer"]);

test("resolveIdentity maps aliases", () => {
    const aliases = [{ from: "com.github.th_ch.youtube_music", to: "YT Music" }];
    assert.equal(P.resolveIdentity("com.github.th_ch.youtube_music", aliases), "YT Music");
    assert.equal(P.resolveIdentity("Spotify", aliases), "Spotify");
});

test("resolveArtUrl adds YouTube fallback", () => {
    assert.equal(P.resolveArtUrl("https://art/1.jpg", "https://www.youtube.com/watch?v=abc"), "https://art/1.jpg");
    assert.equal(P.resolveArtUrl("", "https://www.youtube.com/watch?v=dQw4w9WgXcQ"), "https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg");
    assert.equal(P.resolveArtUrl("", "https://example.com/x"), "");
});

test("pickActivePlayer prefers playing, then default player", () => {
    const players = [
        { identity: "A", isPlaying: false, playbackState: 1 },
        { identity: "Spotify", isPlaying: false, playbackState: 1 },
        { identity: "com.github.th_ch.youtube_music", isPlaying: false, playbackState: 1 }
    ];
    const map = id => P.resolveIdentity(id, [{ from: "com.github.th_ch.youtube_music", to: "YT Music" }]);
    assert.equal(P.pickActivePlayer(players, null, "YT Music", map, 2).identity, "com.github.th_ch.youtube_music");
    assert.equal(P.pickActivePlayer([{ identity: "A", isPlaying: true, playbackState: 0 }, ...players], null, "Spotify", map, 2).identity, "A");
    assert.equal(P.pickActivePlayer(players, players[0], "Spotify", map, 2).identity, "A");
    assert.equal(P.pickActivePlayer([], null, "Spotify", map, 2), null);
});
