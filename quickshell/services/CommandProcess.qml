import QtQuick
import Quickshell.Io

// Reusable Process wrapper that collects stdout/stderr and emits them with
// the exit code, keeping service definitions compact.
Process {
    id: root

    property string stdoutText: ""
    property string stderrText: ""

    signal completed(int exitCode, string stdout, string stderr)

    stdout: StdioCollector {
        onStreamFinished: root.stdoutText = this.text
    }
    stderr: StdioCollector {
        onStreamFinished: root.stderrText = this.text
    }
    onExited: (exitCode, exitStatus) => root.completed(exitCode, root.stdoutText, root.stderrText)
}
