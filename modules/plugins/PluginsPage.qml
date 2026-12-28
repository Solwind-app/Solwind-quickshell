pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Plugins: what drives the fans and the keyboard light now (solwindd's D-Bus Plugins), then Solwind's catalog by
// where it stands here: installed, fits this computer, the others (folded). services/Plugins.qml runs solwind-plugin, as
// the user; plugins are loaded when solwindd starts.
PageBase {
    id: page
    title: I18n.t("Plugins")
    sub: I18n.t("What drives your fans and keyboard light")

    // Each time the page is opened: `solwind plugin` may have changed something meanwhile
    onVisibleChanged: if (visible) Plugins.refresh()
    Component.onCompleted: if (visible) Plugins.refresh()

    readonly property string query: search.text.trim().toLowerCase()
    function matches(...texts) { return query === "" || texts.some(t => String(t).toLowerCase().includes(query)) }

    readonly property var installed: Plugins.plugins.filter(p => p.state !== "none")
    readonly property var fitting: Plugins.plugins.filter(p => p.state === "none" && p.fits === "yes")
    readonly property var otherPlugins: Plugins.plugins.filter(p => p.state === "none" && p.fits !== "yes")
    property bool othersOpen: false
    readonly property bool othersShown: othersOpen || query !== ""

    // ---------- in use now ----------
    component UseRow: GroupItem {
        id: ur
        property string icon
        property string label
        property var plugins: []                  // the D-Bus entries that drive it
        property string none                      // said when there is none
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium
            MaterialIcon { text: ur.icon; color: ur.plugins.length > 0 ? Colours.primary : Colours.fgDim; size: Tokens.font.icon.medium }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                StyledText { Layout.fillWidth: true; text: ur.label; color: Colours.fgDim; font: Tokens.font.label.medium }
                StyledText {
                    Layout.fillWidth: true
                    text: ur.plugins.length > 0 ? ur.plugins.map(p => p.id).join(", ") : ur.none
                    color: ur.plugins.length > 0 ? Colours.fg : Colours.fgDim
                    font: Tokens.font.body.medium
                    wrapMode: Text.Wrap
                }
                StyledText {
                    visible: ur.plugins.some(p => Plugins.viaHelper(p))
                    Layout.fillWidth: true
                    text: I18n.t("Through the fan helper (%1): it comes first for the fans. To take it out: solwind helper remove %2")
                              .arg(Plugins.helperDir.replace(/\/$/, ""))
                              .arg(ur.plugins.filter(p => Plugins.viaHelper(p)).map(p => p.id).join(", "))
                    color: Colours.outlineStrong
                    font: Tokens.font.label.small
                    wrapMode: Text.Wrap
                }
            }
            Chip {
                compact: true
                visible: ur.plugins.length > 0
                text: I18n.t("In use")
                dot: Colours.success
            }
        }
    }

    Group {
        title: I18n.t("In use now")
        UseRow {
            visible: Daemon.connected
            icon: "mode_fan"
            label: I18n.t("Fans")
            plugins: Plugins.running.filter(p => p.kind === "fan" && p.used === true)
            none: I18n.t("No fan plugin is working")
        }
        UseRow {
            visible: Daemon.connected
            icon: "keyboard"
            label: I18n.t("Keyboard light")
            plugins: Plugins.running.filter(p => p.kind === "keyboard" && p.used === true)
            none: I18n.t("No keyboard plugin is working")
        }
        InfoRow {
            visible: !Daemon.connected
            icon: "error"
            label: Daemon.downText
        }
        // A plugin of the fan helper that drives nothing (its hardware isn't here)
        Repeater {
            model: Plugins.helper.filter(h => !Plugins.running.some(p => p.id === h.id && Plugins.viaHelper(p) && p.used === true))
            InfoRow {
                required property var modelData
                visible: Daemon.connected
                icon: "mode_fan"
                label: modelData.id
                sub: I18n.t("Installed for the fan helper, but it doesn't drive the fans now. To take it out: solwind helper remove %1").arg(modelData.id)
            }
        }
    }

    PluginResult { listError: Plugins.loadError }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 44
        radius: height / 2
        color: Colours.surfaceContainer
        RowLayout {
            anchors { fill: parent; leftMargin: Tokens.padding.large; rightMargin: Tokens.padding.large }
            spacing: Tokens.spacing.small
            MaterialIcon { text: "search"; color: Colours.fgDim; size: Tokens.font.icon.medium }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                StyledText {
                    visible: search.text === ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: I18n.t("Search plugins…")
                    color: Colours.fgDim
                    font: Tokens.font.body.small
                }
                TextInput {
                    id: search
                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    color: Colours.fg
                    selectByMouse: true
                    clip: true
                    font: Tokens.font.body.medium
                }
            }
        }
    }

    // ---------- the catalog ----------
    Group {
        visible: Plugins.loaded && Plugins.catalogNote !== ""
        InfoRow { icon: "warning"; label: I18n.t("The plugin list may not be the newest"); sub: Plugins.catalogNote }
    }

    Group {
        visible: !Plugins.loaded
        GroupItem { StyledText { text: I18n.t("Reading…"); color: Colours.fgDim; font: Tokens.font.body.medium } }
    }

    Group {
        title: I18n.t("Installed")
        visible: Plugins.loaded && (page.installed.some(p => page.matches(p.id, p.description)) || Plugins.others.some(o => page.matches(o)))
        Repeater {
            model: page.installed
            PluginRow { visible: page.matches(modelData.id, modelData.description) }
        }
        Repeater {
            model: Plugins.others
            InfoRow {
                required property string modelData
                visible: page.matches(modelData)
                icon: "help"
                label: modelData
                sub: I18n.t("installed, not in the catalog (solwind plugin remove %1)").arg(modelData)
            }
        }
    }

    Group {
        title: I18n.t("Fits this computer")
        visible: Plugins.loaded && page.fitting.some(p => page.matches(p.id, p.description))
        Repeater {
            model: page.fitting
            PluginRow { visible: page.matches(modelData.id, modelData.description) }
        }
    }

    Group {
        title: I18n.t("Others")
        visible: Plugins.loaded && page.otherPlugins.some(p => page.matches(p.id, p.description))
        GroupItem {
            visible: page.query === ""
            clickable: true
            onRowClicked: page.othersOpen = !page.othersOpen
            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.medium
                MaterialIcon { text: "extension"; color: Colours.fgDim; size: Tokens.font.icon.medium }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StyledText {
                        Layout.fillWidth: true
                        text: I18n.t("%1 plugins for other hardware").arg(page.otherPlugins.length)
                        color: Colours.fg
                        font: Tokens.font.body.medium
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: I18n.t("They don't fit this computer, or Solwind can't tell")
                        color: Colours.outlineStrong
                        font: Tokens.font.label.small
                        wrapMode: Text.Wrap
                    }
                }
                MaterialIcon { text: page.othersOpen ? "expand_less" : "expand_more"; color: Colours.fgDim; size: Tokens.font.icon.medium }
            }
        }
        Repeater {
            model: page.othersShown ? page.otherPlugins : []
            PluginRow { visible: page.matches(modelData.id, modelData.description) }
        }
    }

    Group {
        visible: Plugins.loaded && page.query !== ""
                 && !Plugins.plugins.concat(Plugins.others, Plugins.helper).some(p => page.matches(p.id ?? p, p.description ?? ""))
        GroupItem { StyledText { text: I18n.t("No plugin found"); color: Colours.fgDim; font: Tokens.font.body.medium } }
    }

    Group {
        InfoRow {
            icon: "info"
            label: I18n.t("Only the plugins you install are downloaded")
            sub: I18n.t("Each comes from Solwind's catalog at a fixed version (a commit of the Solwind-plugins repository, checked by git), is built on this computer (its build steps run here, as you) and goes into your home folder. No password is needed, except for a fan plugin of the fan helper: that is only a text file, and root keeps it.")
        }
    }
}
