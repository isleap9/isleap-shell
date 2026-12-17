import QtQuick
import QtQuick.Effects

// Image thumbnail clipped to a rounded rectangle using a MultiEffect alpha
// mask. Keeps the asynchronous, downscaled Image source intact.
Item {
    id: root

    property url source: ""
    property int radius: 20
    property bool asynchronous: true
    property size sourceSize: Qt.size(480, 300)
    property int fillMode: Image.PreserveAspectCrop
    property bool smooth: true
    property bool cache: false

    readonly property int status: image.status

    Image {
        id: image
        anchors.fill: parent
        visible: false
        source: root.source
        asynchronous: root.asynchronous
        sourceSize: root.sourceSize
        fillMode: root.fillMode
        smooth: root.smooth
        cache: root.cache
    }

    MultiEffect {
        anchors.fill: parent
        visible: image.status !== Image.Null && root.source != ""
        source: image
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: mask
    }

    Rectangle {
        id: mask
        anchors.fill: parent
        radius: root.radius
        color: "white"
        visible: false
        layer.enabled: true
    }
}
