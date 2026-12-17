.pragma library

// Normalises a configured idle/return action into a dispatchable kind.

function classifyIdleAction(action) {
    if (action === null || action === undefined)
        return null;
    if (Array.isArray(action))
        return action.length > 0 ? { kind: "command", command: action } : null;
    const text = String(action);
    if (text.length === 0)
        return null;
    if (text === "lock")
        return { kind: "lock" };
    if (text === "unlock")
        return { kind: "unlock" };
    if (text === "dpms off")
        return { kind: "dpms", enable: false };
    if (text === "dpms on")
        return { kind: "dpms", enable: true };
    return { kind: "command", command: text };
}
