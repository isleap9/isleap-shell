import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "SettingsSearch.js" as SearchIndex

// Left navigation column: title, page search field and filtered page list.
ColumnLayout {
    id: root

    property var pages: []
    property string selectedId: ""
    property alias query: searchInput.text

    signal pageSelected(string pageId)
    signal resultSelected(string pageId)
    signal escapePressed

    readonly property bool searching: query.trim().length > 0
    readonly property var searchResults: root.searching ? SearchIndex.find(query, root.pages) : []

    function clearQuery(): void {
        searchInput.text = "";
    }

    spacing: 16

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        MaterialIcon {
            icon: "tune"
            size: 22
            color: Colors.primary
        }

        Text {
            Layout.fillWidth: true
            text: "Settings"
            color: Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: 24
            font.weight: Appearance.fonts.weightMedium
        }
    }

    StyledRect {
        Layout.fillWidth: true
        Layout.preferredHeight: 44
        radius: 22
        color: Colors.surface_container_high

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 8
            spacing: 8

            MaterialIcon {
                icon: "search"
                size: 20
                color: searchInput.activeFocus ? Colors.primary : Colors.on_surface_variant

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.hover
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.standardCurve
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text.length === 0
                    text: "Search settings"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.body
                }

                TextInput {
                    id: searchInput
                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.body
                    selectionColor: Colors.primary
                    selectedTextColor: Colors.on_primary
                    clip: true
                    activeFocusOnPress: true
                    Keys.onEscapePressed: event => {
                        if (text.length > 0) {
                            text = "";
                        } else {
                            root.escapePressed();
                        }
                        event.accepted = true;
                    }
                }
            }

            IconButton {
                visible: searchInput.text.length > 0
                diameter: 28
                iconSize: 16
                icon: "close"
                background: Colors.surface_container_highest
                foreground: Colors.on_surface_variant
                onClicked: searchInput.text = ""
            }
        }
    }

    Flickable {
        id: navFlick
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: width
        contentHeight: navColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: navColumn
            width: navFlick.width
            spacing: 4

            SettingsSearchResults {
                visible: root.searching
                width: navFlick.width
                results: root.searchResults
                pages: root.pages
                onResultSelected: pageId => root.resultSelected(pageId)
            }

            Repeater {
                model: root.searching ? [] : root.pages

                delegate: Item {
                    id: navEntry

                    required property var modelData
                    readonly property bool active: root.selectedId === navEntry.modelData.id

                    width: navColumn.width
                    height: 44

                    StyledRect {
                        anchors.fill: parent
                        radius: 22
                        color: navEntry.active
                            ? Colors.secondary_container
                            : (entryMouse.containsMouse ? Colors.surface_container_high : "transparent")

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.anim.hover
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.anim.standardCurve
                            }
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 14
                        spacing: 12

                        MaterialIcon {
                            icon: navEntry.modelData.icon
                            size: 20
                            color: navEntry.active ? Colors.on_secondary_container : Colors.on_surface_variant

                            Behavior on color {
                                ColorAnimation {
                                    duration: Appearance.anim.hover
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.anim.standardCurve
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: navEntry.modelData.title
                            color: navEntry.active ? Colors.on_secondary_container : Colors.on_surface
                            font.family: Appearance.fonts.ui
                            font.pixelSize: Appearance.fonts.body
                            font.weight: navEntry.active ? Appearance.fonts.weightMedium : Appearance.fonts.weightRegular
                            elide: Text.ElideRight
                            opacity: navEntry.modelData.implemented === false ? 0.65 : 1

                            Behavior on color {
                                ColorAnimation {
                                    duration: Appearance.anim.hover
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.anim.standardCurve
                                }
                            }
                        }
                    }

                    StateLayer {
                        radius: 22
                        tint: navEntry.active ? Colors.on_secondary_container : Colors.on_surface
                        hovered: entryMouse.containsMouse
                        pressed: entryMouse.pressed
                    }

                    MouseArea {
                        id: entryMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pageSelected(navEntry.modelData.id)
                    }
                }
            }

        }
    }

    Text {
        Layout.fillWidth: true
        text: "isleap-shell"
        color: Colors.outline
        font.family: Appearance.fonts.ui
        font.pixelSize: 11
    }
}
