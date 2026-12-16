import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.modules.frame

ShellRoot {
    Variants {
        model: Quickshell.screens
        Frame {}
    }

    Variants {
        model: Quickshell.screens
        Reserve {}
    }
}
