import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// After an install or removal: the restart that loads it, and what the command said
ColumnLayout {
    id: result
    property string listError: ""            // why the plugin list couldn't be read ("" = it could, or not said here)

    visible: Plugins.changed || Plugins.message !== "" || listError !== ""
    Layout.fillWidth: true
    spacing: Tokens.spacing.largeIncreased

    // Something changed: solwindd loads plugins when it starts
    Group {
        visible: Plugins.changed
        ButtonRow {
            visible: Plugins.canRestart
            icon: "restart_alt"
            accent: Colours.primary
            label: I18n.t("Restart Solwind to load them")
            sub: I18n.t("The background service starts again; this window may close and open again")
            trailing: "play_arrow"
            enabled: !Plugins.restarting
            onClicked: Plugins.restart()
        }
        InfoRow {
            visible: !Plugins.canRestart
            icon: "restart_alt"
            label: I18n.t("Restart Solwind to load them")
            sub: I18n.t("In a terminal: solwind restart")
        }
    }

    Group {
        visible: Plugins.message !== "" || result.listError !== ""
        InfoRow {
            icon: Plugins.messageError || result.listError !== "" ? "error" : "check_circle"
            label: result.listError !== "" ? I18n.t("The plugin list couldn't be read")
                 : Plugins.messageError ? I18n.t("That didn't work") : I18n.t("Done")
            sub: result.listError !== "" ? result.listError : Plugins.message
        }
    }
}
