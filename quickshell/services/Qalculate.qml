pragma Singleton

import QtQuick
import Quickshell
import "QalcParse.js" as QalcParse

// Async Qalculate wrapper for the launcher calculator. Uses qalc when
// available and falls back to the bundled recursive parser otherwise.
// Stale async results are discarded through requestId, and a new expression
// clears the previous result until its own evaluation completes.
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

    function snapshot(): var {
        return {
            expression: root.expression,
            requestId: root.requestId,
            result: root.result,
            rawResult: root.rawResult,
            error: root.error,
            errorText: root.errorText,
            pending: root.pending
        };
    }

    function applyState(next): void {
        if (!next)
            return;
        root.requestId = next.requestId;
        root.expression = next.expression;
        root.result = next.result;
        root.rawResult = next.rawResult;
        root.error = next.error;
        root.errorText = next.errorText;
        root.pending = next.pending;
    }

    function evaluate(expr: string): void {
        debounce.stop();
        root.applyState(QalcParse.startEvaluation(root.snapshot(), expr));

        if (root.expression === "") {
            if (proc.running)
                proc.running = false;
            return;
        }
        if (!root.available) {
            root.evaluateLocal(root.expression);
            return;
        }
        if (proc.running)
            return;
        debounce.restart();
    }

    function evaluateLocal(expr: string): void {
        const value = Calc.evaluate(expr);
        const formatted = value === null ? "" : Calc.format(value);
        root.applyState(QalcParse.applyLocal(root.snapshot(), formatted, value !== null));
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
            const next = QalcParse.applyOutput(root.snapshot(), root._runId, root._runExpression, exitCode, stdout, stderr);
            if (!next) {
                if (root.available && root.expression !== "")
                    debounce.restart();
                return;
            }
            root.applyState(next);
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
