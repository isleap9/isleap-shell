.pragma library

// Pure parsers for NetEase Cloud Music search and lyric payloads.

function parseSearch(data) {
    const songs = data && data.result && Array.isArray(data.result.songs) ? data.result.songs : [];
    return songs.map(song => ({
        id: String(song.id),
        title: song.name ?? "",
        artist: (song.ar && song.ar[0] && song.ar[0].name) ?? "",
        album: (song.al && song.al.name) ?? "",
        duration: Math.round(Number(song.dt || 0) / 1000)
    }));
}

function parseLyric(data) {
    return {
        lrc: (data && data.lrc && data.lrc.lyric) ? String(data.lrc.lyric) : "",
        instrumental: !!(data && data.nolyric)
    };
}
