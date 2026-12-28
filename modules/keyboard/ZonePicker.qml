import QtQuick
import Caelestia.Config
import qs.components
import qs.services

// Which zones the wheel and the presets colour on a keyboard with several: all of them (-1) or one. In solwindd's order,
// left to right where it knows every zone's place
Flow {
    id: picker
    property var names: []          // Keyboard.zoneNames
    property var colors: []         // "#rrggbb", one per name
    property int current: -1
    signal picked(int zone)

    // (one the service doesn't know the place of is "": it gets its number)
    readonly property var labels: ({ left: I18n.t("Left"), wasd: "WASD", center: I18n.t("Center"), middle: I18n.t("Middle"), right: I18n.t("Right") })
    // "All" shows a colour only while every zone has the same one
    readonly property color common: colors.length > 0 && colors.every(c => c === colors[0]) ? colors[0] : "transparent"

    spacing: Tokens.spacing.small

    Repeater {
        model: picker.names.length + 1
        Chip {
            id: chip
            required property int index
            readonly property int zone: index - 1
            readonly property bool chosen: picker.current === zone

            text: zone < 0 ? I18n.t("All") : picker.labels[picker.names[zone]] ?? I18n.t("Zone %1").arg(zone + 1)
            dot: zone < 0 ? picker.common : picker.colors[zone] ?? "transparent"
            dotSize: 14
            strong: chosen
            border.width: chosen || activeFocus ? 2 : 1
            border.color: activeFocus ? Colours.fg : chosen ? Colours.primary : Colours.outline

            activeFocusOnTab: true
            Accessible.role: Accessible.RadioButton
            Accessible.name: text
            Accessible.focusable: true
            Accessible.checked: chosen
            Accessible.onPressAction: picker.picked(zone)
            Keys.onSpacePressed: picker.picked(zone)
            Keys.onReturnPressed: picker.picked(zone)
            Keys.onEnterPressed: picker.picked(zone)

            StateLayer { onClicked: picker.picked(chip.zone) }
        }
    }
}
