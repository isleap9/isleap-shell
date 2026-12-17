.pragma library

// Pure MPRIS player selection, identity alias and cover-art helpers.

function resolveIdentity(identity, aliases) {
    const raw = String(identity ?? "");
    if (!Array.isArray(aliases))
        return raw;
    for (const alias of aliases) {
        if (alias && alias.from === raw)
            return String(alias.to ?? raw);
    }
    return raw;
}

function resolveArtUrl(artUrl, metadataUrl) {
    const current = String(artUrl ?? "");
    if (current.length > 0)
        return current;
    const url = String(metadataUrl ?? "");
    const match = url.match(/^https:\/\/(?:www\.)?youtube\.com\/watch\?(?:.*&)?v=([\w-]{11})(?:[&#]|$)/);
    if (match)
        return "https://img.youtube.com/vi/" + match[1] + "/hqdefault.jpg";
    return "";
}

function pickActivePlayer(players, manual, defaultIdentity, mapIdentity, stoppedState) {
    const list = Array.from(players ?? []);
    if (list.length === 0)
        return null;
    if (manual && list.indexOf(manual) !== -1)
        return manual;
    for (const player of list) {
        if (player && player.isPlaying)
            return player;
    }
    const target = String(defaultIdentity ?? "");
    if (target.length > 0) {
        for (const player of list) {
            if (player && mapIdentity(player.identity || "") === target)
                return player;
        }
    }
    for (const player of list) {
        if (player && player.playbackState !== stoppedState)
            return player;
    }
    return list[0];
}
