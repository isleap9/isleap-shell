pragma Singleton

import QtQuick
import Quickshell

// Path to the isleap CLI entry script in the repo checkout (install.sh links
// it to ~/.local/bin/isleap).
Singleton {
    readonly property string runner: Quickshell.env("HOME") + "/Documents/GitHub/isleap-shell/scripts/isleap"
}
