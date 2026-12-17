import QtQuick
import qs.config
import qs.services

// Frame-attached notification toasts and the small OSD drawer, plus their
// mask regions for Frame.
Item {
    id: root

    anchors.fill: parent

    property real cutoutX: 0
    property real cutoutY: 0
    property real cutoutRight: 0
    property real cutoutBottom: 0
    property bool screenFocused: true

    readonly property alias toastsMaskX: toasts.maskX
    readonly property alias toastsMaskY: toasts.maskY
    readonly property alias toastsMaskWidth: toasts.maskWidth
    readonly property alias toastsMaskHeight: toasts.maskHeight
    readonly property alias osdMaskX: osd.maskX
    readonly property alias osdMaskY: osd.maskY
    readonly property alias osdMaskWidth: osd.maskWidth
    readonly property alias osdMaskHeight: osd.maskHeight
    readonly property real osdWidth: osd.fullWidth
    readonly property real osdHeight: osd.fullHeight

    Toasts {
        id: toasts
        cutoutLeft: root.cutoutX
        cutoutTop: root.cutoutY
        cutoutRight: root.cutoutRight
        cutoutBottom: root.cutoutBottom
        screenFocused: root.screenFocused
    }

    Osd {
        id: osd
        cutoutX: root.cutoutX
        cutoutY: root.cutoutY
        cutoutRight: root.cutoutRight
        cutoutBottom: root.cutoutBottom
        screenFocused: root.screenFocused
    }
}
