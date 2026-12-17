import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Clickable path segments with inline editing. Click a parent segment to
// navigate; click the current folder name (or the edit button / Ctrl+L) to
// edit the path in place — the text field supports selecting/copying with the
// mouse or Ctrl+C, typing a new path and Enter to navigate. Right-click a
// segment to copy the current path to the clipboard.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property string path: "/"
    property bool editing: false

    signal navigate(string path)
    signal copyRequested
    signal editClosed

    readonly property var segments: {
        const value = String(root.path || "/");
        if (value === "/" || value.length === 0)
            return [{ label: "/", path: "/" }];
        const parts = value.split("/").filter(part => part.length > 0);
        const out = [{ label: "/", path: "/" }];
        let accumulated = "";
        for (let i = 0; i < parts.length; i++) {
            accumulated += "/" + parts[i];
            out.push({ label: parts[i], path: accumulated });
        }
        return out;
    }

    implicitWidth: 120
    implicitHeight: 36

    onPathChanged: {
        if (root.editing) {
            root.editing = false;
            root.editClosed();
        }
    }

    onSegmentsChanged: Qt.callLater(root.scrollToEnd)

    onEditingChanged: {
        if (!root.editing)
            return;
        pathInput.text = root.path;
        Qt.callLater(() => {
            if (!root.editing)
                return;
            pathInput.forceActiveFocus();
            pathInput.selectAll();
        });
    }

    function scrollToEnd(): void {
        const maxX = Math.max(0, flick.contentWidth - flick.width);
        flick.contentX = maxX;
    }

    function beginEdit(): void {
        root.editing = true;
    }

    function cancelEdit(byBlur): void {
        if (!root.editing)
            return;
        root.editing = false;
        if (!byBlur)
            root.editClosed();
    }

    function commitEdit(): void {
        if (!root.editing)
            return;
        const target = pathInput.text.trim();
        root.editing = false;
        root.editClosed();
        if (target.length > 0)
            root.navigate(target);
    }

    // Inline path editor (covers the whole breadcrumb while editing).
    StyledRect {
        visible: root.editing
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: 34
        radius: 12
        color: Colors.surface_container_high
        border.width: 1
        border.color: Colors.primary

        TextInput {
            id: pathInput

            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            selectByMouse: true
            color: Colors.on_surface
            selectionColor: Colors.primary
            selectedTextColor: Colors.on_primary
            font.family: screenTokens.fonts.mono
            font.pixelSize: 12

            Keys.onReturnPressed: event => {
                root.commitEdit();
                event.accepted = true;
            }
            Keys.onEnterPressed: event => {
                root.commitEdit();
                event.accepted = true;
            }
            Keys.onEscapePressed: event => {
                root.cancelEdit(false);
                event.accepted = true;
            }
            onActiveFocusChanged: {
                if (!activeFocus && root.editing)
                    root.cancelEdit(true);
            }
        }
    }

    Flickable {
        id: flick

        visible: !root.editing
        anchors.left: parent.left
        anchors.right: editButton.left
        anchors.rightMargin: 2
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        clip: true
        contentWidth: crumbs.width
        contentHeight: crumbs.height
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.HorizontalFlick
        interactive: contentWidth > width

        Row {
            id: crumbs
            height: flick.height

            Repeater {
                model: root.segments

                delegate: Row {
                    id: segment

                    required property var modelData
                    required property int index
                    readonly property bool last: segment.index === root.segments.length - 1

                    height: crumbs.height

                    StyledRect {
                        anchors.verticalCenter: parent.verticalCenter
                        width: label.implicitWidth + 16
                        height: 30
                        radius: 10
                        color: crumbMouse.containsMouse ? Colors.surface_container_highest : "transparent"

                        Behavior on color {
                            CAnim {}
                        }

                        Text {
                            id: label
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, 160)
                            text: segment.modelData.label
                            elide: Text.ElideMiddle
                            color: segment.last ? Colors.on_surface : Colors.on_surface_variant
                            font.family: screenTokens.fonts.ui
                            font.pixelSize: screenTokens.fonts.secondary
                            font.weight: segment.last ? screenTokens.fonts.weightMedium : screenTokens.fonts.weightRegular
                        }

                        StateLayer {
                            radius: 10
                            hovered: crumbMouse.containsMouse
                            pressed: crumbMouse.pressed
                        }

                        MouseArea {
                            id: crumbMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton)
                                    root.copyRequested();
                                else if (segment.last)
                                    root.beginEdit();
                                else
                                    root.navigate(segment.modelData.path);
                            }
                        }
                    }

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !segment.last
                        icon: "chevron_right"
                        size: 16
                        color: Colors.on_surface_variant
                        opacity: 0.7
                    }
                }
            }
        }
    }

    FmIconButton {
        id: editButton

        visible: !root.editing
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30
        diameter: 30
        iconSize: 16
        icon: "edit"
        tooltip: "Edit or copy path (Ctrl+L · right-click copies)"
        onClicked: root.beginEdit()
    }
}
