.pragma library

// Parses the stdout of `command -v` probes so services can avoid spawning
// optional binaries that are not installed (Quickshell warns when a Process
// fails to start, and periodic retries would spam the log).

function findTools(output) {
    const found = {};
    for (const raw of String(output ?? "").split(/\r?\n/)) {
        const name = raw.trim();
        if (name.length > 0)
            found[name] = true;
    }
    return found;
}

function hasTool(output, name) {
    return !!findTools(output)[String(name ?? "")];
}
