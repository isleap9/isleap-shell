.pragma library

// Parses gdbus monitor output lines from org.freedesktop.login1 into the
// handful of session events the shell cares about.

function parseLine(line) {
    const text = String(line || "");
    if (text.includes("PrepareForSleep"))
        return { kind: "sleep", sleeping: /\(true/.test(text) };
    if (text.includes(".Session.Unlock"))
        return { kind: "unlock" };
    if (text.includes(".Session.Lock"))
        return { kind: "lock" };
    return null;
}
