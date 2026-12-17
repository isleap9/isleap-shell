import QtQuick
import qs.config

// Typed motion animation mirroring Caelestia's Anim component. Defaults to
// DefaultSpatial (500 ms expressive spatial), matching Caelestia's Anim {}.
NumberAnimation {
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

    property int type: Anim.DefaultSpatial

    duration: {
        switch (type) {
        case Anim.StandardSmall:
            return Appearance.anim.small;
        case Anim.Standard:
            return Appearance.anim.normal;
        case Anim.StandardLarge:
            return Appearance.anim.large;
        case Anim.StandardExtraLarge:
            return Appearance.anim.extraLarge;
        case Anim.EmphasizedSmall:
            return Appearance.anim.small;
        case Anim.Emphasized:
            return Appearance.anim.normal;
        case Anim.EmphasizedLarge:
            return Appearance.anim.large;
        case Anim.EmphasizedExtraLarge:
            return Appearance.anim.extraLarge;
        case Anim.FastSpatial:
            return Appearance.anim.fastSpatial;
        case Anim.DefaultSpatial:
            return Appearance.anim.defaultSpatial;
        case Anim.SlowSpatial:
            return Appearance.anim.slowSpatial;
        case Anim.FastEffects:
            return Appearance.anim.fastEffects;
        case Anim.DefaultEffects:
            return Appearance.anim.defaultEffects;
        case Anim.SlowEffects:
            return Appearance.anim.slowEffects;
        default:
            return Appearance.anim.normal;
        }
    }

    easing.type: Easing.BezierSpline
    easing.bezierCurve: {
        switch (type) {
        case Anim.FastSpatial:
            return Appearance.anim.fastSpatialCurve;
        case Anim.DefaultSpatial:
            return Appearance.anim.defaultSpatialCurve;
        case Anim.SlowSpatial:
            return Appearance.anim.slowSpatialCurve;
        case Anim.FastEffects:
            return Appearance.anim.fastEffectsCurve;
        case Anim.DefaultEffects:
            return Appearance.anim.defaultEffectsCurve;
        case Anim.SlowEffects:
            return Appearance.anim.slowEffectsCurve;
        case Anim.EmphasizedSmall:
        case Anim.Emphasized:
        case Anim.EmphasizedLarge:
        case Anim.EmphasizedExtraLarge:
            return Appearance.anim.emphasizedCurve;
        default:
            return Appearance.anim.standardCurve;
        }
    }
}
