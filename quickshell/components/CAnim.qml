import QtQuick
import qs.config

// Caelestia's color-change default: 300 ms expressive slow effects.
ColorAnimation {
    duration: Appearance.anim.slowEffects
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Appearance.anim.slowEffectsCurve
}
