import QtQuick
import qs.config

// Anchor animation with the same type tokens as Anim. Defaults to spatial.
AnchorAnimation {
    enum Type {
        StandardSmall = 0,
        Standard,
        StandardLarge,
        StandardExtraLarge,
        EmphasizedSmall,
        Emphasized,
        EmphasizedLarge,
        EmphasizedExtraLarge,
        FastSpatial,
        DefaultSpatial,
        SlowSpatial,
        FastEffects,
        DefaultEffects,
        SlowEffects
    }

    property int type: AnchorAnim.DefaultSpatial

    duration: {
        switch (type) {
        case AnchorAnim.StandardSmall:
            return Appearance.anim.small;
        case AnchorAnim.Standard:
            return Appearance.anim.normal;
        case AnchorAnim.StandardLarge:
            return Appearance.anim.large;
        case AnchorAnim.StandardExtraLarge:
            return Appearance.anim.extraLarge;
        case AnchorAnim.EmphasizedSmall:
            return Appearance.anim.small;
        case AnchorAnim.Emphasized:
            return Appearance.anim.normal;
        case AnchorAnim.EmphasizedLarge:
            return Appearance.anim.large;
        case AnchorAnim.EmphasizedExtraLarge:
            return Appearance.anim.extraLarge;
        case AnchorAnim.FastSpatial:
            return Appearance.anim.fastSpatial;
        case AnchorAnim.DefaultSpatial:
            return Appearance.anim.defaultSpatial;
        case AnchorAnim.SlowSpatial:
            return Appearance.anim.slowSpatial;
        case AnchorAnim.FastEffects:
            return Appearance.anim.fastEffects;
        case AnchorAnim.DefaultEffects:
            return Appearance.anim.defaultEffects;
        case AnchorAnim.SlowEffects:
            return Appearance.anim.slowEffects;
        default:
            return Appearance.anim.normal;
        }
    }

    easing.type: Easing.BezierSpline
    easing.bezierCurve: {
        switch (type) {
        case AnchorAnim.FastSpatial:
            return Appearance.anim.fastSpatialCurve;
        case AnchorAnim.DefaultSpatial:
            return Appearance.anim.defaultSpatialCurve;
        case AnchorAnim.SlowSpatial:
            return Appearance.anim.slowSpatialCurve;
        case AnchorAnim.FastEffects:
            return Appearance.anim.fastEffectsCurve;
        case AnchorAnim.DefaultEffects:
            return Appearance.anim.defaultEffectsCurve;
        case AnchorAnim.SlowEffects:
            return Appearance.anim.slowEffectsCurve;
        case AnchorAnim.EmphasizedSmall:
        case AnchorAnim.Emphasized:
        case AnchorAnim.EmphasizedLarge:
        case AnchorAnim.EmphasizedExtraLarge:
            return Appearance.anim.emphasizedCurve;
        default:
            return Appearance.anim.standardCurve;
        }
    }
}
