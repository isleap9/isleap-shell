import QtQuick

// Fade the current content out, swap the component, fade new content in.
// Mirrors Caelestia's AnimLoader timing defaults.
Loader {
    id: root

    property Component sourceComp
    property bool isComplete
    property int outAnimType: Anim.FastEffects
    property int inAnimType: Anim.DefaultEffects

    asynchronous: true

    Component.onCompleted: {
        root.isComplete = true;
        root.sourceComponent = root.sourceComp;
    }

    onSourceCompChanged: {
        if (root.isComplete)
            anim.restart();
    }

    SequentialAnimation {
        id: anim
        running: false

        Anim {
            target: root
            property: "opacity"
            to: 0
            type: root.outAnimType
        }
        ScriptAction {
            script: root.sourceComponent = root.sourceComp
        }
        Anim {
            target: root
            property: "opacity"
            to: 1
            type: root.inAnimType
        }
    }
}
