pragma ComponentBehavior: Bound

import QtQuick
import "NmcliParse.js" as Parse

// Resolves saved NetworkManager connection names to their SSIDs so the
// wireless list can flag known networks and forget failed profiles.
QtObject {
    id: root

    property var _names: []
    property int _index: 0
    property var _results: []
    property var _map: ({})
    property string _currentName: ""

    signal savedRows(var rows)
    signal resolved(var ssids, var ssidToName)

    property CommandProcess savedProc: CommandProcess {
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        onCompleted: (exitCode, out, err) => {
            if (exitCode === 0)
                root.applySaved(out);
        }
    }

    property CommandProcess ssidProc: CommandProcess {
        onCompleted: (exitCode, out, err) => root.handleSsid(out)
    }

    function refresh(): void {
        if (!root.savedProc.running)
            root.savedProc.running = true;
    }

    function applySaved(text): void {
        const rows = Parse.parseSavedConnections(text);
        root.savedRows(rows);
        root._names = rows.filter(row => row.type === "802-11-wireless").map(row => row.name);
        root._index = 0;
        root._results = [];
        root._map = {};
        root.nextSsid();
    }

    function nextSsid(): void {
        if (root._index >= root._names.length) {
            root.resolved(root._results, root._map);
            return;
        }
        root._currentName = root._names[root._index];
        root.ssidProc.command = ["nmcli", "-g", "802-11-wireless.ssid", "connection", "show", root._currentName];
        root.ssidProc.running = true;
    }

    function handleSsid(out): void {
        const ssid = String(out ?? "").trim();
        if (ssid.length > 0 && root._currentName.length > 0) {
            root._results.push(ssid);
            root._map[ssid.toLowerCase()] = root._currentName;
        }
        root._index++;
        root.nextSsid();
    }
}
