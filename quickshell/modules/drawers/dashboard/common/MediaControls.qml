import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.config
import qs.services

// Transport controls matching the reference: tonal round shuffle/prev/next/
// loop buttons around a filled play/pause button that stretches to fill the
// remaining width and rounds into a 12px square while playing.
RowLayout {
    id: root

    property bool compact: false
    readonly property real mainIconSize: root.compact ? 18 : 24

    spacing: 4

    readonly property real buttonHeight: {
        const h = playBtn.implicitHeight;
        return h % 2 !== 0 ? h + 1 : h;
    }

    Layout.fillWidth: true
    Layout.preferredHeight: root.buttonHeight
    Layout.maximumHeight: root.buttonHeight

    DashIconButton {
        id: shuffleBtn

        visible: !root.compact
        type: DashIconButton.Tonal
        isRound: true
        shapeMorph: true
        icon: "shuffle"
        iconSize: 18
        iconWeight: 500
        checked: Player.shuffle
        disabled: !Player.shuffleSupported
        Layout.preferredWidth: Math.round(shuffleBtn.implicitHeight * 0.9)
        Layout.preferredHeight: root.buttonHeight
        onClicked: Player.toggleShuffle()
    }

    DashIconButton {
        id: prevBtn

        type: DashIconButton.Tonal
        isRound: true
        shapeMorph: true
        icon: "skip_previous"
        iconSize: root.mainIconSize
        disabled: !Player.canPrevious
        Layout.preferredWidth: root.buttonHeight
        Layout.preferredHeight: root.buttonHeight
        onClicked: Player.previous()
    }

    DashIconButton {
        id: playBtn

        isRound: true
        shapeMorph: true
        icon: Player.playing ? "pause" : "play_arrow"
        iconSize: root.mainIconSize
        checked: Player.playing
        disabled: !Player.canToggle
        Layout.fillWidth: true
        Layout.preferredHeight: root.buttonHeight
        onClicked: Player.toggle()
    }

    DashIconButton {
        id: nextBtn

        type: DashIconButton.Tonal
        isRound: true
        shapeMorph: true
        icon: "skip_next"
        iconSize: root.mainIconSize
        disabled: !Player.canNext
        Layout.preferredWidth: root.buttonHeight
        Layout.preferredHeight: root.buttonHeight
        onClicked: Player.next()
    }

    DashIconButton {
        id: loopBtn

        visible: !root.compact
        type: DashIconButton.Tonal
        isRound: true
        shapeMorph: true
        icon: Player.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
        iconSize: 18
        iconWeight: 500
        checked: Player.loopState !== MprisLoopState.None
        disabled: !Player.loopSupported
        Layout.preferredWidth: Math.round(loopBtn.implicitHeight * 0.9)
        Layout.preferredHeight: root.buttonHeight
        onClicked: Player.cycleLoop()
    }
}
