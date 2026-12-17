pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "LauncherSearch.js" as Search
import "LauncherEmoji.js" as EmojiData

// Temporary emoji result provider kept working until the final launcher
// cleanup moves the isleap emoji extension into its own service.
Singleton {
    id: root

    readonly property var emojis: EmojiData.emojis()

    function emojiResults(query: string, limit: int): var {
        const needle = query.trim();
        const scored = [];
        for (const emoji of root.emojis) {
            const score = Search.scoreText(`${emoji.label} ${emoji.keywords}`, needle, true);
            if (score >= 0)
                scored.push({ emoji: emoji, score: score });
        }
        if (needle)
            scored.sort((a, b) => b.score - a.score || a.emoji.label.localeCompare(b.emoji.label));
        return scored.slice(0, limit).map(item => ({
            kind: "emoji",
            id: "emoji:" + item.emoji.char,
            appId: "",
            name: item.emoji.label,
            description: "Copy " + item.emoji.char,
            icon: "",
            iconImage: "",
            emoji: item.emoji.char,
            copyText: item.emoji.char,
            payload: null
        }));
    }
}
