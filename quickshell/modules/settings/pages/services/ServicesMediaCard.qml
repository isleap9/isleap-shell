import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import qs.modules.settings.editors

// Global media and lyrics settings: backend fallback chain, preferred MPRIS
// player, identity aliases and the local lyrics directory.
Card {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    readonly property var lyricsBackendOptions: [
        { value: "auto", label: "Auto (local → LRCLIB → NetEase)" },
        { value: "local", label: "Local files first (local → LRCLIB → NetEase)" },
        { value: "lrclib", label: "LRCLIB first (LRCLIB → NetEase → local)" },
        { value: "netease", label: "NetEase first (NetEase → local → LRCLIB)" }
    ]

    title: "Media & lyrics"
    subtitle: "MPRIS player selection, identity aliases and the local/remote lyrics backend chain. Global across monitors."

    SettingRow {
        Layout.fillWidth: true
        label: "Lyrics backend"
        description: "Backend preference for synced lyrics. Backends are tried in order (local .lrc files, LRCLIB, NetEase) and fall back to the next when one is unavailable or finds nothing; Local files starts the same chain as Auto."

        SettingDropdown {
            implicitWidth: 320
            options: root.lyricsBackendOptions
            current: Config.services.lyricsBackend
            onSelected: value => Config.services.lyricsBackend = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        label: "Default player"
        description: "Preferred MPRIS player identity (or its aliased display name) when nothing is currently playing. Empty falls back to paused players, then the first registered player."

        SettingTextField {
            implicitWidth: 240
            maximumLength: 128
            placeholderText: "Spotify"
            text: Config.services.defaultPlayer
            onEdited: value => Config.services.defaultPlayer = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        label: "Player aliases"
        description: "Rename MPRIS player identities for display and matching: each row maps an MPRIS identity (from) to a friendly display name (to). Rows stay until deleted."

        PlayerAliasesEditor {
            Layout.preferredWidth: 440
            value: Config.services.playerAliases
            onEdited: list => Config.services.playerAliases = list
        }
    }

    SettingRow {
        Layout.fillWidth: true
        label: "Lyrics directory"
        description: "Directory containing local .lrc lyrics files. Supports ~/ paths; leave empty to skip the local backend and fall back to the remote backends."

        SettingTextField {
            implicitWidth: 240
            maximumLength: 512
            placeholderText: "~/Music/Lyrics/"
            text: Config.paths.lyricsDir
            onEdited: value => Config.paths.lyricsDir = value
        }
    }
}
