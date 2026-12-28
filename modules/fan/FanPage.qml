import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.components
import qs.modules.plugins

// View only: solwindd keeps the fan settings and profiles and restores them; services/FanState.qml and Nbfc.qml pass
// them on.
// Wide window: the chart on top, the fans below it, NBFC and the profiles side by side at the bottom, the CPU / GPU /
// iGPU tiles in a column on the right. Narrow window: one column, the temperatures pinned at the top.
PageBase {
    id: page
    adaptive: true
    title: wide ? "" : I18n.t("Fan control")
    sub: !wide && Nbfc.configId !== "" ? Nbfc.configId : ""
    showPinned: !wide

    pinnedContent: TempCard {}
    side: TempCard {
        vertical: true
        Layout.preferredWidth: 220
        Layout.fillWidth: false
        Layout.fillHeight: true
    }

    Suggestion { id: suggestion }

    HistoryCard { stepPx: page.wide ? 16 : 22 }

    // No fan plugin installed: the temperatures only
    Group {
        visible: Nbfc.noPlugin && !suggestion.forFans
        InfoRow {
            icon: "extension_off"
            label: I18n.t("No fan plugin is working")
            sub: I18n.t("Solwind shows the temperatures, but can't control the fans. No fan plugin is installed, or the installed one found no driver here or was built for another Solwind: see the Plugins page, then restart Solwind.")
        }
    }

    // Why the fans can't be changed now, whatever it is (a stopped NBFC has its own row below, with the way to start it)
    Group {
        visible: !Nbfc.noPlugin && !Nbfc.canWrite && (!Nbfc.hasService || Nbfc.running)
        InfoRow {
            icon: "error"
            label: I18n.t("Fan speeds can't be changed now")
            sub: Nbfc.whyNot
        }
    }

    // NBFC isn't running: say so first, with the way to start it
    Group {
        visible: Nbfc.hasService && !Nbfc.running
        ButtonRow {
            icon: "error"
            accent: Colours.error
            label: I18n.t("The NBFC service is not running")
            sub: Nbfc.noConfig ? I18n.t("No NBFC config is selected yet, so NBFC can't start. Pick one below in \"NBFC config\" (the recommend button finds configs that may fit this laptop).")
                               : I18n.t("Fan control is not possible. Restart it from Solwind or with `sudo systemctl start nbfc_service`.")
            trailing: Nbfc.noConfig ? "" : "play_arrow"
            enabled: !Nbfc.noConfig
            onClicked: Nbfc.startService()
        }
    }

    // Fan settings are locked while nothing can be written
    ColumnLayout {
        visible: !Nbfc.noPlugin
        Layout.fillWidth: true
        spacing: Tokens.spacing.large
        enabled: Nbfc.canWrite
        opacity: enabled ? 1 : 0.4
        Behavior on opacity { Anim { type: Anim.DefaultEffects } }

        StyledText {
            visible: Nbfc.fans.length === 0
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: Nbfc.hasService ? I18n.t("No fan information. The service may not be running or no config is selected.")
                                  : I18n.t("No fan information.")
            color: Colours.fgDim
            font: Tokens.font.body.small
        }

        Group {
            visible: Nbfc.fans.length > 0 && Nbfc.canSetSpeeds
            ToggleRow {
                icon: "mode_fan"
                label: I18n.t("Global")
                sub: I18n.t("When on, the same settings are written to every fan")
                controlled: true
                checked: FanState.globalOn
                onToggled: v => FanState.setGlobalOn(v)
            }
        }

        // Global on: one card for all the fans. Off: one card per fan.
        GridLayout {
            id: fansGrid
            visible: !FanState.globalOn
            Layout.fillWidth: true
            // side by side only when each fan still gets room for its curve
            columns: Math.max(1, Math.min(Nbfc.fans.length, fansGrid.width >= 560 ? 2 : 1))
            columnSpacing: Tokens.spacing.large
            rowSpacing: Tokens.spacing.large
            Repeater {
                model: Nbfc.fans.length
                FanCard {
                    Layout.alignment: Qt.AlignTop
                    fanIndex: index
                    name: I18n.t("Fan %1").arg(index + 1)
                    subtitle: info ? info.name : ""
                    active: !FanState.globalOn
                }
            }
        }
        FanCard {
            visible: Nbfc.fans.length > 0 && FanState.globalOn
            isGlobal: true
            name: I18n.t("Global")
            subtitle: I18n.t("When on, the same settings are written to every fan")
        }
    }

    // NBFC's settings only exist with its plugin (Nbfc.hasService)
    GridLayout {
        Layout.fillWidth: true
        columns: page.wide && Nbfc.hasService ? 2 : 1
        columnSpacing: Tokens.spacing.large
        rowSpacing: Tokens.spacing.largeIncreased
        ColumnLayout {
            visible: Nbfc.hasService
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: Tokens.spacing.largeIncreased
            ServiceCard {}
            ConfigCard {}
        }
        ColumnLayout {
            visible: !Nbfc.noPlugin
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: Tokens.spacing.largeIncreased
            ProfileCard {
                visible: Nbfc.fans.length > 0
                enabled: Nbfc.canWrite
                opacity: enabled ? 1 : 0.4
            }
            // Every fan plugin's that can set speeds: the core applies it, whatever drives the fans
            Group {
                visible: Nbfc.canSetSpeeds
                SliderRow {
                    icon: "local_fire_department"
                    label: I18n.t("Safety limit (Fixed/Curve fans go to 100% above it)")
                    value: (Nbfc.safety - 70) / 25
                    readout: Math.round(70 + shown * 25) + "°C"
                    onMoved: v => Nbfc.setSafety(Math.round(70 + v * 25))
                }
            }
        }
    }
}
