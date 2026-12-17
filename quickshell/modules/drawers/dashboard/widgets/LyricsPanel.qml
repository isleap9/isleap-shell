import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "../common"

// Lyrics column on the Media tab, matching the reference: header row with
// 24px lyrics icon, 16pt "Lyrics" title and an info button (with a compact
// backend/offset panel), fade-masked synced lyric list that scrolls centered
// on the active line, loading / no-lyrics states and a tonal SplitButton at
// the bottom showing the current MPRIS player.
Item {
    id: root

    property bool paneActive: true
    property bool infoOpen: false

    readonly property bool hasSynced: Lyrics.synced && Lyrics.lines.length > 0
    readonly property var lineModel: {
        if (root.hasSynced)
            return Lyrics.lines;
        const text = String(Lyrics.plainText || "");
        if (text.length === 0)
            return [];
        return text.split(/\r?\n/).map(line => ({ time: -1, text: line }));
    }
    readonly property bool showLyrics: !Lyrics.loading && Lyrics.hasLyrics && root.lineModel.length > 0
    readonly property string emptyMessage: {
        if (Lyrics.instrumental)
            return "Instrumental track";
        if (Lyrics.error.length > 0 && Lyrics.error !== "No lyrics found")
            return Lyrics.error;
        return "No lyrics found";
    }
    readonly property string playerName: Player.available
        ? (Player.identity.length > 0 ? Player.identity : "Media player")
        : "No players"

    implicitWidth: 300

    function syncPosition(): void {
        if (!root.showLyrics)
            return;
        if (!root.hasSynced) {
            list.positionViewAtBeginning();
            return;
        }
        if (list.currentIndex >= 0)
            list.positionViewAtIndex(list.currentIndex, ListView.Center);
    }

    Connections {
        target: Lyrics
        function onLinesChanged() { Qt.callLater(root.syncPosition); }
        function onPlainTextChanged() { Qt.callLater(root.syncPosition); }
        function onActiveChanged() {
            if (Lyrics.active)
                Qt.callLater(root.syncPosition);
        }
    }

    Component.onCompleted: Qt.callLater(root.syncPosition)

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.leftMargin: 12
        spacing: 12

        RowLayout {
            Layout.bottomMargin: -12
            Layout.fillWidth: true
            spacing: 12
            z: 1

            DIcon {
                Layout.topMargin: 3
                icon: "lyrics"
                size: 18
                color: Colors.on_surface
            }

            DText {
                Layout.fillWidth: true
                text: "Lyrics"
                size: 16
                weight: Font.Medium
                color: Colors.on_surface
            }

            Item {
                implicitWidth: moreIcon.implicitWidth * 0.9
                implicitHeight: moreIcon.implicitHeight * 0.9

                DIcon {
                    id: moreIcon
                    anchors.centerIn: parent
                    icon: "more_vert"
                    size: 18
                    color: Colors.on_surface
                }

                DashState {
                    anchors.fill: parent
                    radius: 12
                    color: Colors.on_surface
                    onClicked: root.infoOpen = !root.infoOpen
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Rectangle {
                id: fadeMask

                anchors.fill: parent
                visible: false
                layer.enabled: true
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0) }
                    GradientStop { position: 0.1; color: "black" }
                    GradientStop { position: 0.9; color: "black" }
                    GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0) }
                }
            }

            Item {
                id: lyricsArea

                anchors.fill: parent
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: fadeMask
                    autoPaddingEnabled: false
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    opacity: Lyrics.loading ? 1 : 0
                    visible: opacity > 0.001
                    spacing: 16

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 60 + 12 * 2
                        implicitHeight: implicitWidth
                        radius: implicitWidth / 2
                        color: Colors.primary_container

                        LoadingShape {
                            anchors.centerIn: parent
                            implicitSize: 60
                            containsIcon: true
                            animated: true
                            color: Colors.primary
                        }
                    }

                    DText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Loading lyrics..."
                        color: Colors.on_surface_variant
                        size: 16
                        weight: Font.Medium
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    opacity: !Lyrics.loading && !root.showLyrics ? 1 : 0
                    visible: opacity > 0.001
                    spacing: 8

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }

                    DIcon {
                        Layout.alignment: Qt.AlignHCenter
                        icon: "sentiment_sad"
                        size: 48
                        color: Colors.outline
                    }

                    DText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.emptyMessage
                        color: Colors.outline
                        size: 16
                        weight: Font.Medium
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        width: Math.min(implicitWidth, layout.width)
                    }
                }

                ListView {
                    id: list

                    anchors.fill: parent
                    anchors.topMargin: parent.height * 0.05
                    anchors.bottomMargin: parent.height * 0.05
                    displayMarginBeginning: parent.height * 0.05
                    displayMarginEnd: parent.height * 0.05
                    opacity: root.showLyrics ? 1 : 0
                    visible: opacity > 0.001
                    clip: true

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                    spacing: 8
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.lineModel
                    currentIndex: root.hasSynced ? Lyrics.activeIndex : -1
                    highlightRangeMode: ListView.ApplyRange
                    highlightMoveDuration: Appearance.anim.standardLarge
                    highlightMoveVelocity: -1
                    preferredHighlightBegin: (height - (currentItem?.implicitHeight ?? 0)) / 2
                    preferredHighlightEnd: (height + (currentItem?.implicitHeight ?? 0)) / 2

                    delegate: DText {
                        id: lyric

                        required property var modelData
                        required property int index

                        width: ListView.view.width
                        text: modelData.text || ". . ."
                        size: 14
                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        color: ListView.isCurrentItem
                            ? Colors.primary
                            : (lineMouse.containsMouse ? Colors.on_surface : Colors.outline)
                        opacity: 1

                        layer.enabled: ListView.isCurrentItem
                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: Colors.primary
                            shadowOpacity: 0.5
                            shadowBlur: 0.6
                            blur: 0.4
                        }

                        MouseArea {
                            id: lineMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: lyric.modelData.time >= 0 && Player.canSeek
                                ? Qt.PointingHandCursor
                                : Qt.ArrowCursor
                            onClicked: {
                                if (lyric.modelData.time >= 0 && Player.canSeek)
                                    Player.seekTo(lyric.modelData.time);
                            }
                        }
                    }
                }
            }
        }

        DashSplitButton {
            id: split

            Layout.alignment: Qt.AlignHCenter
            tonal: true
            disabled: !Player.available
            icon: Player.available ? "animated_images" : "music_off"
            text: root.playerName
            minLeftWidth: Math.max(0, layout.width - split.expandWidth - 2)
            labelMaxWidth: Math.max(40, minLeftWidth - 24 - 8 - 1 - 24)
            onClicked: Player.selectNextPlayer()
        }
    }

    StyledRect {
        opacity: root.infoOpen ? 1 : 0
        visible: opacity > 0.001
        scale: root.infoOpen ? 1 : 0.9
        transformOrigin: Item.TopRight
        z: 10
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 4
        implicitWidth: infoLayout.implicitWidth + 32
        implicitHeight: infoLayout.implicitHeight + 32
        radius: 12
        color: Colors.surface_container_highest

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
        Behavior on scale {
            Anim {
                type: Anim.DefaultSpatial
            }
        }

        ColumnLayout {
            id: infoLayout

            anchors.centerIn: parent
            spacing: 4

            DText {
                text: "Backend: LRCLIB"
                color: Colors.on_surface_variant
                size: 12
            }

            DText {
                text: "Selected candidate: " + (Player.title || "-") + " | " + (Player.artist || "-") + " | " + (Player.album || "-")
                color: Colors.on_surface_variant
                size: 12
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                width: Math.min(implicitWidth, 200)
            }

            DText {
                text: "Offset: 0 ms"
                color: Colors.on_surface_variant
                size: 12
            }
        }
    }
}
