.pragma library

function parseList(text) {
    const out = [];
    if (typeof text !== "string" || text.trim() === "")
        return out;
    let data;
    try {
        data = JSON.parse(text);
    } catch (e) {
        return out;
    }
    if (!data || typeof data !== "object" || Array.isArray(data))
        return out;
    const names = Object.keys(data);
    for (let ni = 0; ni < names.length; ni++) {
        const name = names[ni];
        const flavours = data[name];
        if (!flavours || typeof flavours !== "object" || Array.isArray(flavours))
            continue;
        const flavourNames = Object.keys(flavours);
        for (let fi = 0; fi < flavourNames.length; fi++) {
            const flavour = flavourNames[fi];
            const colours = flavours[flavour];
            if (!colours || typeof colours !== "object" || Array.isArray(colours))
                continue;
            out.push({ name: name, flavour: flavour, colours: colours });
        }
    }
    out.sort((a, b) => (a.name + a.flavour).localeCompare(b.name + b.flavour));
    return out;
}

function parseCurrent(text) {
    const lines = String(text === undefined || text === null ? "" : text)
        .split(/\r?\n/)
        .map(l => l.trim());
    return {
        name: lines[0] || "",
        flavour: lines[1] || "",
        variant: lines[2] || ""
    };
}

function variantsList() {
    return [
        { variant: "vibrant", icon: "sentiment_very_dissatisfied", name: "Vibrant",
          description: "A high chroma palette. The primary palette's chroma is at maximum." },
        { variant: "tonalspot", icon: "android", name: "Tonal Spot",
          description: "Default for Material theme colours. A pastel palette with a low chroma." },
        { variant: "expressive", icon: "compare_arrows", name: "Expressive",
          description: "A medium chroma palette. The primary palette's hue is different from the seed colour, for variety." },
        { variant: "fidelity", icon: "compare", name: "Fidelity",
          description: "Matches the seed colour, even if the seed colour is very bright (high chroma)." },
        { variant: "content", icon: "sentiment_calm", name: "Content",
          description: "Almost identical to fidelity." },
        { variant: "fruitsalad", icon: "nutrition", name: "Fruit Salad",
          description: "A playful theme - the seed colour's hue does not appear in the theme." },
        { variant: "rainbow", icon: "looks", name: "Rainbow",
          description: "A playful theme - the seed colour's hue does not appear in the theme." },
        { variant: "neutral", icon: "contrast", name: "Neutral",
          description: "Close to greyscale, a hint of chroma." },
        { variant: "monochrome", icon: "filter_b_and_w", name: "Monochrome",
          description: "All colours are greyscale, no chroma." }
    ];
}

function probeFailure(exitCode) {
    return Number(exitCode) === 0 ? "" : "isleap CLI not available";
}

function failureMessage(exitCode, stdout, stderr, fallback) {
    if (Number(exitCode) === 0)
        return "";
    const message = String(stderr || stdout || "").trim();
    return message !== "" ? message : String(fallback || "Request failed");
}
