import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// M3 slider + numeric readout used by settings rows. Values are real units
// (minimum..maximum), snapped to `step`.
RowLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property real minimum: 0
    property real maximum: 1
    property real step: 0.05
    property real value: 0
    property string icon: ""
    property string suffix: ""
    property int decimals: 0
    property bool signedValue: false
    property int sliderWidth: 220

    signal moved(real value)

    spacing: 12

    function format(v: real): string {
        const n = Math.abs(v) < Math.abs(step) / 2 ? 0 : v;
        const text = Number(n).toFixed(decimals);
        if (signedValue && n > 0)
            return "+" + text + suffix;
        return text + suffix;
    }

    M3Slider {
        id: slider
        Layout.preferredWidth: root.sliderWidth
        Layout.preferredHeight: 40
        Layout.maximumHeight: 40
        Layout.alignment: Qt.AlignVCenter
        icon: root.icon
        value: root.maximum > root.minimum
            ? Math.max(0, Math.min(1, (root.value - root.minimum) / (root.maximum - root.minimum)))
            : 0
        stepSize: root.maximum > root.minimum ? root.step / (root.maximum - root.minimum) : 0.05

        onMoved: v => {
            const raw = root.minimum + v * (root.maximum - root.minimum);
            const snapped = Math.round((raw - root.minimum) / root.step) * root.step + root.minimum;
            const clamped = Math.max(root.minimum, Math.min(root.maximum, snapped));
            root.moved(Number(clamped.toFixed(Math.max(2, root.decimals + 1))));
        }
    }

    Text {
        Layout.preferredWidth: 54
        Layout.alignment: Qt.AlignVCenter
        horizontalAlignment: Text.AlignRight
        text: root.format(root.minimum + slider.current * (root.maximum - root.minimum))
        color: Colors.on_surface
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
        font.weight: screenTokens.fonts.weightMedium
    }
}
