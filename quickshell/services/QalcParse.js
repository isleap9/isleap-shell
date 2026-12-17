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

function startEvaluation(previous, expression) {
    const state = previous && typeof previous === "object" ? previous : {};
    const previousId = Number(state.requestId);
    const trimmed = String(expression === undefined || expression === null ? "" : expression).trim();
    return {
        expression: trimmed,
        requestId: (isFinite(previousId) ? previousId : 0) + 1,
        result: "",
        rawResult: "",
        error: false,
        errorText: "",
        pending: trimmed !== ""
    };
}

function applyLocal(state, formatted, valid) {
    const result = valid ? String(formatted === undefined || formatted === null ? "" : formatted) : "";
    return {
        expression: state.expression,
        requestId: state.requestId,
        result: result,
        rawResult: result,
        error: !valid,
        errorText: valid ? "" : "Invalid expression",
        pending: false
    };
}

function applyOutput(state, runId, runExpression, exitCode, stdout, stderr) {
    if (!state || !state.pending)
        return null;
    if (Number(runId) !== Number(state.requestId))
        return null;
    const run = String(runExpression === undefined || runExpression === null ? "" : runExpression);
    if (run !== state.expression)
        return null;
    const parsed = parseOutput(stdout, stderr, exitCode);
    return {
        expression: state.expression,
        requestId: state.requestId,
        result: parsed.result,
        rawResult: parsed.raw,
        error: parsed.error,
        errorText: parsed.error
            ? (String(stderr === undefined || stderr === null ? "" : stderr).trim() || parsed.result)
            : "",
        pending: false
    };
}

function displayText(state) {
    if (!state || typeof state !== "object")
        return "Type an expression to calculate";
    const expression = String(state.expression === undefined || state.expression === null ? "" : state.expression).trim();
    if (expression === "")
        return "Type an expression to calculate";
    if (state.pending)
        return "Calculating...";
    if (state.error)
        return String(state.errorText || state.result || "Invalid expression");
    return String(state.result === undefined || state.result === null ? "" : state.result);
}

function isCopyable(state) {
    if (!state || state.pending)
        return false;
    return String(state.rawResult === undefined || state.rawResult === null ? "" : state.rawResult) !== "";
}
