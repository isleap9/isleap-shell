.pragma library

// Minimal LRC parser for synced lyrics: extracts [mm:ss.xx] timestamps and
// strips enhanced word tags (<mm:ss.xx>) from the lyric text.

function parse(text) {
    const lines = [];
    const tag = /\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]/g;
    const wordTag = /<\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?>/g;
    for (const raw of String(text || "").split(/\r?\n/)) {
        tag.lastIndex = 0;
        const times = [];
        let match = tag.exec(raw);
        while (match !== null) {
            let seconds = Number(match[1]) * 60 + Number(match[2]);
            if (match[3]) {
                const frac = match[3].length === 3 ? Number(match[3]) / 1000 : Number(match[3]) / 100;
                seconds += frac;
            }
            if (isFinite(seconds))
                times.push(seconds);
            match = tag.exec(raw);
        }
        if (times.length === 0)
            continue;
        const lyric = raw.replace(tag, "").replace(wordTag, "").trim();
        if (lyric.length === 0)
            continue;
        for (const time of times)
            lines.push({ time: time, text: lyric });
    }
    lines.sort((a, b) => a.time - b.time);
    return lines;
}
