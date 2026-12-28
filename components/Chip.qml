import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.services

// Small status pill: an optional dot or icon and a text
Rectangle {
    id: c
    property string text
    property string icon: ""
    property color dot: "transparent"         // a coloured dot before the text (status)
    property int dotSize: 8                   // a bigger one is a colour sample: it gets an outline
    property bool strong: false               // tinted (secondary container) instead of the neutral container
    property bool compact: false              // smaller, for chips inside a row (the Plugins page)

    implicitHeight: row.implicitHeight + (compact ? Tokens.padding.small : Tokens.padding.small * 2)
    implicitWidth: row.implicitWidth + (compact ? Tokens.padding.medium : Tokens.padding.large) * 2
    radius: height / 2
    color: strong ? Colours.secondaryContainer : Colours.surfaceHigh
    Behavior on color { CAnim {} }
    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Tokens.spacing.small
        Rectangle {
            visible: c.dot.a > 0
            implicitWidth: c.dotSize; implicitHeight: c.dotSize; radius: c.dotSize / 2
            color: c.dot
            border { width: c.dotSize > 8 ? 1 : 0; color: Colours.outline }
        }
        MaterialIcon { visible: c.icon !== ""; text: c.icon; color: c.strong ? Colours.fgOnSecondaryContainer : Colours.fgDim; size: Tokens.font.icon.small; fill: 1 }
        StyledText { text: c.text; color: c.strong ? Colours.fgOnSecondaryContainer : Colours.fg; font: c.compact ? Tokens.font.label.small : Tokens.font.label.large }
    }
}
