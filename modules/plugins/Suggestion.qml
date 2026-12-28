import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Offers the catalog's plugins that fit this computer while nothing drives the fans or the keyboard light, so nobody has
// to find the Plugins page first. Only offers: the list is the one already here (Plugins.peek), nothing is downloaded or
// installed until Install is clicked. "Not now" is remembered (Settings.dismissed).
ColumnLayout {
    id: root

    readonly property var offers: {
        if (!Daemon.connected || Daemon.versionMismatch) return []
        // No suggestion for a kind that is driven, or has a plugin installed already (the Plugins page says why not used)
        const taken = Plugins.running.filter(p => p.used === true)
            .concat(Plugins.plugins.filter(p => p.state !== "none"))
            .map(p => p.kind)
        if (Plugins.helper.length > 0) taken.push("fan")
        return Plugins.plugins.filter(p => p.state === "none" && p.fits === "yes" && (p.needs ?? "") === ""
                                           && taken.indexOf(p.kind) < 0 && Settings.dismissed.indexOf(p.id) < 0)
    }
    readonly property bool forFans: offers.some(p => p.kind === "fan")

    // (a plugin being installed from here keeps its row, with "Working…", until it is done)
    visible: offers.length > 0 || Plugins.changed || Plugins.messageError
    Layout.fillWidth: true
    spacing: Tokens.spacing.largeIncreased

    Component.onCompleted: Plugins.peek()

    ColumnLayout {
        visible: root.offers.length > 0
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        Group {
            title: I18n.t("A plugin fits this computer")
            Repeater {
                model: root.offers
                PluginRow {}
            }
        }
        // (not a row of the group: its corners don't follow rows that are made anew, as after an install)
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.small
            spacing: Tokens.spacing.medium
            StyledText {
                Layout.fillWidth: true
                text: I18n.t("Nothing is downloaded until you click Install. Every plugin is on the Plugins page.")
                wrapMode: Text.Wrap
                color: Colours.fgDim
                font: Tokens.font.label.small
            }
            Btn {
                textOnly: true
                enabled: !Plugins.busy
                text: I18n.t("Not now")
                onClicked: Settings.dismiss(root.offers.map(p => p.id))
            }
        }
    }

    PluginResult { visible: Plugins.changed || Plugins.messageError }
}
