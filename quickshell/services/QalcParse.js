.pragma library

function qalcCommand(expression) {
    return ["qalc", "-t", "-set", "unicode off", String(expression === undefined || expression === null ? "" : expression)];
}

function stripAnsi(text) {
    return String(text === undefined || text === null ? "" : text).replace(/\u001b\[[0-9;]*m/g, "");
}

function parseOutput(stdout, stderr, exitCode) {
    const out = stripAnsi(stdout).trim();
    const err = stripAnsi(stderr).trim();
    const combined = out + "\n" + err;
    const error = Number(exitCode) !== 0
        || /^\s*(error|warning)\b/i.test(combined)
        || /\b(error|warning):/i.test(combined);
    return {
        result: out,
        raw: out,
        error: error
    };
}
