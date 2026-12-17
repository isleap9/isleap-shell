import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "../../services/NotifRules.js" as NotifRules

// Notification body preview/expanded text with markdown detection and link
// activation, shared by notification cards.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property string body: ""
    property bool expanded: false

    signal linkActivated(string link)

    readonly property bool hasBody: root.body.length > 0
    readonly property int bodyTextFormat: NotifRules.isMarkdownBody(root.body) ? Text.MarkdownText : Text.PlainText

    implicitHeight: root.expanded
        ? (root.hasBody ? bodyText.implicitHeight : 0)
        : (root.hasBody ? bodyPreview.implicitHeight : 0)
    height: implicitHeight
    visible: root.hasBody

    Text {
        id: bodyPreview
        width: root.width
        visible: root.hasBody
        enabled: !root.expanded
        text: root.body
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
        elide: Text.ElideRight
        maximumLineCount: 1
        textFormat: root.bodyTextFormat
        opacity: root.expanded ? 0 : 1

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    Text {
        id: bodyText
        width: root.width
        visible: root.hasBody
        enabled: root.expanded
        text: root.body
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        textFormat: root.bodyTextFormat
        opacity: root.expanded ? 1 : 0

        onLinkActivated: link => root.linkActivated(link)

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }
}
