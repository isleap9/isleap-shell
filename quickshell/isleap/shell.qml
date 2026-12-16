import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.modules.frame
import qs.modules.settings

ShellRoot {
    Variants {
        model: Quickshell.screens
        Frame {}
    }

    Variants {
        model: Quickshell.screens
        Reserve {}
    }

    SettingsWindow {}
}
