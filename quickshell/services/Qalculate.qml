pragma Singleton

import QtQuick
import Quickshell
import "QalcParse.js" as QalcParse

// Async Qalculate wrapper for the launcher calculator. Uses qalc when
// available and falls back to the bundled recursive parser otherwise.
// Stale async results are discarded through requestId.
Singleton {
    id: root

    property bool available: false
    property string expression: ""
    property string result: ""
    property string rawResult: ""
    property bool error: false
    property string errorText: ""
    property bool pending: false

    property int requestId: 0
    property int _runId: 0
    property string _runExpression: ""

    function evaluate(expr: string): void {
        const trimmed = String(expr === undefined || expr === null ? "" : expr).trim();
        root.requestId += 1;
        root.expression = trimmed;
        root.error = false;
        root.errorText = "";
        debounce.stop();

        if (trimmed === "") {
            if (proc.running)
                proc.running = false;
            root.result = "";
            root.rawResult = "";
            root.pending = false;
            return;
        }

        root.pending = true;
        if (!root.available) {
            root.evaluateLocal(trimmed);
            return;
        }
        if (proc.running)
            return;
        debounce.restart();
    }

    function evaluateLocal(expr: string): void {
        const value = Calc.evaluate(expr);
        root.pending = false;
        if (value === null) {
            root.result = "";
            root.rawResult = "";
            root.error = true;
            root.errorText = "Invalid expression";
            return;
        }
        const formatted = Calc.format(value);
        root.result = formatted;
        root.rawResult = formatted;
        root.error = false;
        root.errorText = "";
    }

    function startRun(): void {
        if (!root.available)
            return;
        const expr = root.expression.trim();
        if (expr === "" || proc.running)
            return;
        root._runId = root.requestId;
        root._runExpression = expr;
        proc.command = QalcParse.qalcCommand(expr);
        proc.running = true;
    }

    Timer {
        id: debounce
        interval: 150
        repeat: false
        onTriggered: root.startRun()
    }

    CommandProcess {
        id: proc
        onCompleted: (exitCode, stdout, stderr) => {
            const finishedId = root._runId;
            const finishedExpr = root._runExpression;
            if (finishedId !== root.requestId || finishedExpr !== root.expression) {
                if (root.available && root.expression !== "")
                    debounce.restart();
                return;
            }
            const parsed = QalcParse.parseOutput(stdout, stderr, exitCode);
            root.result = parsed.result;
            root.rawResult = parsed.raw;
            root.error = parsed.error;
            root.errorText = parsed.error
                ? (String(stderr || "").trim() || parsed.result)
                : "";
            root.pending = false;
        }
    }

    CommandProcess {
        id: probe
        running: true
        command: ["sh", "-c", "command -v qalc >/dev/null 2>&1 && printf 'qalc\\n'"]
        onCompleted: (exitCode, stdout, stderr) => {
            root.available = exitCode === 0 && String(stdout || "").indexOf("qalc") >= 0;
            if (root.available && root.expression !== "")
                root.evaluate(root.expression);
        }
    }
}
