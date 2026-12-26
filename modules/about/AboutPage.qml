import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.services

// What Solwind is, its version, where it comes from and its license
PageBase {
    id: page
    title: I18n.t("About")
    sub: I18n.t("Fan control and keyboard lighting for laptops")

    function open(url) { Quickshell.execDetached(["xdg-open", url]) }

    Group {
        InfoRow { icon: "info"; label: "Solwind"; value: Daemon.connected ? Daemon.version : I18n.t("No background service") }
        InfoRow { icon: "web_asset"; label: "Solwind-quickshell"; value: Daemon.windowVersion }
        InfoRow {
            icon: "gavel"
            label: I18n.t("License")
            sub: I18n.t("Free software, without any warranty")
            value: "GPL-3.0"
        }
        InfoRow {
            icon: "smart_toy"
            label: I18n.t("Built with AI assistance")
            sub: I18n.t("I reviewed parts of the code myself and tested the features my own laptop has before publishing it.")
        }
    }
    Group {
        title: I18n.t("Source")
        ButtonRow {
            icon: "code"
            label: "Solwind"
            sub: "github.com/Solwind-app/Solwind"
            trailing: "open_in_new"
            onClicked: page.open("https://github.com/Solwind-app/Solwind")
        }
        ButtonRow {
            icon: "extension"
            label: "Solwind-plugins"
            sub: "github.com/Solwind-app/Solwind-plugins"
            trailing: "open_in_new"
            onClicked: page.open("https://github.com/Solwind-app/Solwind-plugins")
        }
        ButtonRow {
            icon: "palette"
            label: "Caelestia"
            sub: I18n.t("The look of this window comes from its settings app")
            trailing: "open_in_new"
            onClicked: page.open("https://github.com/caelestia-dots")
        }
    }
}
