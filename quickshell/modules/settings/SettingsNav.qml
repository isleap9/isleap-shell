import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "SettingsSearch.js" as SearchIndex

// Left navigation column: title, search field, grouped page list with a
// scrollbar and auto-scroll to the active page, or cross-page search results.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property var pages: []
    property string selectedId: ""
    property alias query: searchInput.text
    property Item activeEntry: null

    signal pageSelected(string pageId)
    signal resultSelected(string pageId)
    signal escapePressed

    readonly property bool searching: query.trim().length > 0
    readonly property var searchResults: root.searching ? SearchIndex.find(query, root.pages) : []

    readonly property var groupedPages: {
        const groups = [];
        for (let i = 0; i < root.pages.length; i++) {
            const page = root.pages[i];
            const section = page.section || "More";
            let group = null;
            for (let j = 0; j < groups.length; j++) {
                if (groups[j].section === section) {
                    group = groups[j];
                    break;
                }
            }
            if (!group) {
                group = { section: section, pages: [] };
                groups.push(group);
            }
            group.pages.push(page);
        }
        return groups;
    }

    function clearQuery(): void {
        searchInput.text = "";
    }

    function scrollToActive(): void {
        if (!root.activeEntry || root.searching || !navFlick)
            return;
        const y = root.activeEntry.mapToItem(navColumn, 0, 0).y;
        const h = root.activeEntry.height;
        const maxY = Math.max(0, navColumn.implicitHeight - navFlick.height);
        let target = navFlick.contentY;
        if (y < target + 8)
            target = Math.max(0, y - 12);
        else if (y + h > target + navFlick.height - 8)
            target = Math.min(maxY, y + h - navFlick.height + 12);
        if (Math.abs(target - navFlick.contentY) > 0.5) {
            navScroll.to = target;
            navScroll.restart();
        }
    }

    onSelectedIdChanged: Qt.callLater(root.scrollToActive)
    Component.onCompleted: Qt.callLater(root.scrollToActive)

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
            font.family: screenTokens.fonts.ui
            font.pixelSize: 24
            font.weight: screenTokens.fonts.weightMedium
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
                    CAnim {}
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: opacity > 0.001
                    opacity: searchInput.text.length === 0 ? 1 : 0
                    text: "Search settings"
                    color: Colors.on_surface_variant
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.body

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                }

                TextInput {
                    id: searchInput
                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    color: Colors.on_surface
                    font.family: screenTokens.fonts.ui
                    font.pixelSize: screenTokens.fonts.body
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

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        Flickable {
            id: navFlick
            anchors.fill: parent
            contentWidth: width
            contentHeight: navColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: navColumn
                // Reserve a gutter on the right so the scrollbar never overlaps
                // the active pill or hover surfaces.
                width: navFlick.width - 20
                spacing: 2

                SettingsSearchResults {
                    visible: opacity > 0.001
                    opacity: root.searching ? 1 : 0
                    width: navColumn.width
                    results: root.searchResults
                    pages: root.pages
                    onResultSelected: pageId => root.resultSelected(pageId)

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                }

                Repeater {
                    model: root.searching ? [] : root.groupedPages

                    delegate: Column {
                        id: groupColumn

                        required property var modelData
                        readonly property var entries: groupColumn.modelData.pages || []

                        width: navColumn.width
                        spacing: 2

                        Item {
                            width: groupColumn.width
                            height: 30

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 16
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 6
                                text: groupColumn.modelData.section
                                color: Colors.outline
                                font.family: screenTokens.fonts.ui
                                font.pixelSize: 11
                                font.weight: screenTokens.fonts.weightMedium
                                font.letterSpacing: 0.8
                                font.capitalization: Font.AllUppercase
                            }
                        }

                        Repeater {
                            model: groupColumn.entries

                            delegate: Item {
                                id: navEntry

                                required property var modelData
                                readonly property bool active: root.selectedId === navEntry.modelData.id

                                width: groupColumn.width
                                height: 44

                                Component.onCompleted: {
                                    if (navEntry.active) {
                                        root.activeEntry = navEntry;
                                        Qt.callLater(root.scrollToActive);
                                    }
                                }
                                onActiveChanged: {
                                    if (navEntry.active) {
                                        root.activeEntry = navEntry;
                                        Qt.callLater(root.scrollToActive);
                                    }
                                }

                                StyledRect {
                                    anchors.fill: parent
                                    radius: 22
                                    color: navEntry.active
                                        ? Colors.secondary_container
                                        : (entryMouse.containsMouse ? Colors.surface_container_high : "transparent")

                                    Behavior on color {
                                        CAnim {}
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
                                            CAnim {}
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: navEntry.modelData.title
                                        color: navEntry.active ? Colors.on_secondary_container : Colors.on_surface
                                        font.family: screenTokens.fonts.ui
                                        font.pixelSize: screenTokens.fonts.body
                                        font.weight: navEntry.active ? screenTokens.fonts.weightMedium : screenTokens.fonts.weightRegular
                                        elide: Text.ElideRight
                                        opacity: navEntry.modelData.implemented === false ? 0.65 : 1

                                        Behavior on color {
                                            CAnim {}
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
            }
        }

        ScrollBar {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 12
            flickable: navFlick
            z: 10
        }

        NumberAnimation {
            id: navScroll
            target: navFlick
            property: "contentY"
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    Text {
        Layout.fillWidth: true
        text: "isleap-shell"
        color: Colors.outline
        font.family: screenTokens.fonts.ui
        font.pixelSize: 11
    }
}
