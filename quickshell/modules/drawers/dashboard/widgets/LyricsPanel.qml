import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Lyrics panel on the Media tab. Synced LRC lines scroll with playback and
// can be clicked to seek; plain lyrics are shown as a scrollable text block.
Item {
    id: root

    readonly property bool showList: !Lyrics.loading && !Lyrics.instrumental && Lyrics.hasLyrics && Lyrics.synced
    readonly property bool showPlain: !Lyrics.loading && !Lyrics.instrumental && Lyrics.hasLyrics && !Lyrics.synced
    readonly property bool showMessage: !root.showList && !root.showPlain

    function scrollToActive(): void {
        if (lineList.count > 0 && Lyrics.activeIndex >= 0)
            lineList.positionViewAtIndex(Lyrics.activeIndex, ListView.Center);
    }

    Connections {
        target: Lyrics
        function onActiveIndexChanged() { Qt.callLater(root.scrollToActive); }
        function onLinesChanged() { Qt.callLater(root.scrollToActive); }
        function onSyncedChanged() { Qt.callLater(root.scrollToActive); }
    }

    ListView {
        id: lineList

        anchors.fill: parent
        visible: root.showList
        clip: true
        spacing: 6
        model: Lyrics.lines
        boundsBehavior: Flickable.StopAtBounds

        header: Item {
            width: 1
            height: Math.max(0, lineList.height * 0.36)
        }

        footer: Item {
            width: 1
            height: Math.max(0, lineList.height * 0.36)
        }

        delegate: Item {
            id: lineItem

            required property int index
            required property var modelData
            readonly property bool active: Lyrics.activeIndex === lineItem.index

            width: lineList.width
            implicitHeight: lyricText.implicitHeight + 6

            Text {
                id: lyricText

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: lineItem.modelData.text
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                color: lineItem.active ? Colors.primary : Colors.on_surface_variant
                opacity: lineItem.active ? 1 : 0.55
                font.family: Appearance.fonts.ui
                font.pixelSize: lineItem.active ? 16 : 14
                font.weight: lineItem.active ? Appearance.fonts.weightMedium : Appearance.fonts.weightRegular

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.standard
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.standardCurve
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: Player.canSeek
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                    if (Player.canSeek)
                        Player.seekTo(lineItem.modelData.time);
                }
            }
        }
    }

    Flickable {
        id: plainView

        anchors.fill: parent
        visible: root.showPlain
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: plainText.implicitHeight

        Text {
            id: plainText
            width: plainView.width - 8
            text: Lyrics.plainText
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: 14
            lineHeight: 1.15
        }
    }

    Column {
        anchors.centerIn: parent
        visible: root.showMessage
        spacing: 8

        MaterialIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            icon: Lyrics.loading ? "hourglass_empty" : (Lyrics.instrumental ? "music_note" : "lyrics")
            size: 36
            color: Colors.on_surface_variant
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Lyrics.loading
                ? "Loading lyrics…"
                : (Lyrics.instrumental
                    ? "Instrumental track"
                    : (Lyrics.error.length > 0 ? Lyrics.error : "No lyrics found for this track"))
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: 13
        }
    }
}
