import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.daemons
import qs.modules
import qs.modules.frame
import qs.modules.settings
import qs.modules.filemanager
import qs.modules.background

ShellRoot {
    Component.onCompleted: {
        Wallpaper.ensureStarted();
        Toaster;
        SessionManager;
        BatteryMonitor;
        IdleInhibit;
        IdleMonitors;
        Vpn;
        Cava;
        Recorder;
    }

    Variants {
        model: Quickshell.screens
        WallpaperWindow {}
    }

    Variants {
        model: Quickshell.screens
        WallpaperVideo {}
    }

    Variants {
        model: Quickshell.screens
        Background {}
    }

    Variants {
        model: Quickshell.screens
        Frame {}
    }

    Variants {
        model: Quickshell.screens
        Reserve {}
    }

    SettingsWindow {}

    Picker {}

    Variants {
        model: FileManager.windows
        FileManagerWindow {}
    }
}
