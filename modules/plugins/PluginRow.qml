import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// One catalog plugin: its kind, name, description, where it stands (chips), and what can be done with it (the Plugins
// page, and the suggestion on the fan page)
GroupItem {
    id: row
    required property var modelData
    readonly property string st: modelData.state
    readonly property bool isInstalled: st !== "none"
    readonly property bool mine: Plugins.busyId === modelData.id
    readonly property var live: isInstalled ? Plugins.runningOf(modelData) : undefined
    readonly property string helperFirst: modelData.helperFirst ?? ""
    readonly property string needs: modelData.needs ?? ""
    // What it does now: in use | not used (loaded, nothing for it, or the fan helper's comes first) | off |
    // not loaded (solwindd hasn't loaded it: it starts again first, or it was built for another Solwind)
    readonly property string use: !isInstalled ? ""
        : !modelData.enabled ? "off"
        : st === "sdk" ? "stale"
        : !Daemon.connected ? ""
        : live === undefined ? (helperFirst !== "" && modelData.kind === "fan" ? "unused" : "pending")
        : live.used === true ? "used" : "unused"

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.medium
        MaterialIcon {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: 2
            text: row.modelData.kind === "fan" ? "mode_fan" : "keyboard"
            color: row.use === "used" ? Colours.primary : Colours.fgDim
            size: Tokens.font.icon.medium
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                StyledText { Layout.fillWidth: true; text: row.modelData.id; color: Colours.fg; font: Tokens.font.body.medium; elide: Text.ElideRight }
                StyledText { Layout.fillWidth: true; text: row.modelData.description; wrapMode: Text.Wrap; color: Colours.outlineStrong; font: Tokens.font.label.small }
            }
            Flow {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small
                Chip {
                    compact: true
                    visible: row.mine
                    strong: true
                    icon: "hourglass_top"
                    text: I18n.t("Working… (downloading and building can take a minute)")
                }
                Chip {
                    compact: true
                    visible: !row.mine && row.use !== ""
                    strong: row.use === "used"
                    dot: row.use === "used" ? Colours.success : row.use === "off" ? Colours.outlineStrong : Colours.warning
                    text: row.use === "used" ? I18n.t("In use")
                        : row.use === "off" ? I18n.t("Turned off")
                        : row.use === "unused" ? I18n.t("Not used")
                        : row.use === "stale" ? I18n.t("Built for another Solwind")
                        : I18n.t("Loaded when Solwind starts again")
                }
                Chip {
                    compact: true
                    visible: !row.mine && (row.st === "update" || row.st === "hand" || row.st === "local")
                    strong: row.st === "update"
                    icon: row.st === "update" ? "upgrade" : "folder"
                    text: row.st === "update" ? I18n.t("Update available")
                        : row.st === "hand" ? I18n.t("Installed by hand") : I18n.t("From a local folder")
                }
                Chip {
                    compact: true
                    visible: row.modelData.helper === true
                    icon: "shield"
                    text: I18n.t("Asks for your password")
                }
                Chip {
                    compact: true
                    visible: row.needs !== ""
                    icon: "upgrade"
                    text: I18n.t("Needs Solwind %1").arg(row.needs)
                }
                Chip {
                    compact: true
                    visible: row.modelData.fits === "yes" || row.modelData.fits === "no"
                    dot: row.modelData.fits === "yes" ? Colours.success : Colours.outlineStrong
                    text: row.modelData.fits === "yes" ? I18n.t("Fits here") : I18n.t("Doesn't fit here")
                }
                Chip {
                    compact: true
                    icon: row.modelData.tested ? "verified" : "science"
                    text: row.modelData.tested ? I18n.t("Tested") : I18n.t("Not tested yet")
                }
            }
            StyledText {
                visible: (row.modelData.tested ?? "") !== ""
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                font: Tokens.font.label.small
                color: Colours.outlineStrong
                text: I18n.t("Tested on: %1").arg(row.modelData.tested ?? "")
            }
            StyledText {
                visible: row.helperFirst !== "" && row.modelData.kind === "fan"
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                font: Tokens.font.label.small
                color: Colours.primary
                text: I18n.t("Not used for the fans while the fan helper's %1 finds its fans (it comes first)").arg(row.helperFirst)
            }
        }
        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: Tokens.spacing.small
            Toggle {
                visible: row.isInstalled && row.modelData.helper !== true
                Layout.alignment: Qt.AlignHCenter
                enabled: !Plugins.busy
                controlled: true
                checked: row.modelData.enabled
                onToggled: v => Plugins.setEnabled(row.modelData, v)
            }
            Btn {
                visible: row.needs === "" && (row.st === "none" || row.st === "update" || row.st === "sdk" || row.st === "hand")
                Layout.alignment: Qt.AlignHCenter
                enabled: !Plugins.busy
                filled: row.st !== "none" || row.modelData.fits === "yes"
                icon: row.st === "none" ? "download" : "update"
                text: row.st === "none" ? I18n.t("Install") : I18n.t("Update")
                onClicked: Plugins.install(row.modelData)
            }
            Btn {
                visible: row.isInstalled
                Layout.alignment: Qt.AlignHCenter
                enabled: !Plugins.busy
                textOnly: true
                text: I18n.t("Remove")
                onClicked: Plugins.remove(row.modelData)
            }
        }
    }
}
