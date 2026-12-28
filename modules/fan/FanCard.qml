import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

Card {
    id: fan
    property string name: "Fan"
    property string subtitle: ""
    property bool isGlobal: false
    property int fanIndex: 0
    property bool active: true               // false on the per-fan cards while Global is on
    readonly property var info: Nbfc.fans[fanIndex]   // (the Global card: the first fan's)
    // The setting this card shows and changes: solwindd's, nothing is kept here
    readonly property var st: (isGlobal ? FanState.globalSt : FanState.fanSt[fanIndex]) ?? ({})
    readonly property int mode: st.mode ?? 0 // 0 Auto, 1 Fixed, 2 Curve
    readonly property var srcKeys: ["cpu", "gpu", "max"]   // the temperature followed in Curve mode
    readonly property bool allowed: isGlobal ? FanState.globalOn : active
    function change(fields) { isGlobal ? FanState.changeAll(fields) : FanState.change(info.id, fields) }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        MaterialIcon { text: "mode_fan"; color: Colours.primary; size: Tokens.font.icon.medium }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText { text: fan.name; color: Colours.fg; font: Tokens.font.title.small }
            StyledText { Layout.fillWidth: true; text: fan.subtitle; elide: Text.ElideRight; color: Colours.fgDim; font: Tokens.font.label.small }
        }
        ColumnLayout {
            visible: !fan.isGlobal
            spacing: 0
            StyledText {
                Layout.alignment: Qt.AlignRight
                text: fan.info ? Math.round(fan.info.current) + "%" : "—"
                color: Colours.primary
                font: Tokens.font.label.large
            }
            // Real RPM: only if the driver reports trustworthy values (always 0 on some models)
            StyledText {
                readonly property real rpm: fan.info?.rpm ?? NaN
                visible: isFinite(rpm)
                Layout.alignment: Qt.AlignRight
                text: Math.round(rpm) + " RPM"
                color: Colours.fgDim
                font: Tokens.font.label.small
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 12
        enabled: fan.allowed
        opacity: fan.allowed ? 1 : 0.35
        Behavior on opacity { Anim {} }

        Segment {
            visible: Nbfc.canSetSpeeds
            model: [I18n.t("Auto"), I18n.t("Fixed"), I18n.t("Curve")]
            controlled: true
            current: fan.mode
            onPicked: i => fan.change({ mode: i })
        }

        // Auto, but the driver has one mode for every fan and another fan has a speed (Fans "linked")
        StyledText {
            id: linkedText
            visible: !fan.isGlobal && fan.info?.state === "linked"
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: I18n.t("Follows the other fan: this driver has one mode for all fans, so this one runs at the highest speed set for them.")
            color: Colours.primary
            font: Tokens.font.label.small
        }

        // Auto: the NBFC config's own curve (read-only) + copy it into your own curve
        readonly property var cfgCurve: Nbfc.configCurves[fan.fanIndex] ?? null
        StyledText {
            visible: fan.mode === 0 && !linkedText.visible
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: parent.cfgCurve
                ? I18n.t("Uses the NBFC config's curve") + (fan.isGlobal ? " " + I18n.t("(showing Fan 1's)") : "") + " · " + I18n.t("slow-down ~%1°C").arg(parent.cfgCurve.hyst)
                : !Nbfc.hasService ? I18n.t("The firmware decides the speed.")
                : (Nbfc.configCurves.length > 0 ? I18n.t("The config defines no threshold table; NBFC uses its own default.") : I18n.t("Uses the curve from the config."))
            color: Colours.fgDim
            font: Tokens.font.label.small
        }
        CurveEditor {
            visible: fan.mode === 0 && parent.cfgCurve !== null
            Layout.fillWidth: true
            readOnly: true
            points: parent.cfgCurve ? parent.cfgCurve.points : []
            smoothCurve: false
            liveTemp: fan.info?.temp ?? NaN
        }
        Btn {
            visible: fan.mode === 0 && parent.cfgCurve !== null
            Layout.fillWidth: true
            icon: "edit"
            text: I18n.t("Edit this curve")
            onClicked: {
                const c = parent.cfgCurve
                fan.change({ mode: 2, curve: c.points, smooth: false, hyst: c.hyst, src: "cpu" })
            }
        }

        SliderRow {
            visible: fan.mode === 1
            flat: true
            label: I18n.t("Fixed speed")
            value: fan.st.fixed ?? 0.5
            readout: Math.round(shown * 100) + "%"
            onMoved: v => fan.change({ fixed: v })
        }

        // Temperature source (only meaningful with a discrete GPU)
        RowLayout {
            visible: fan.mode === 2 && Sensors.hasGpu
            Layout.fillWidth: true
            spacing: 10
            StyledText { text: I18n.t("Temperature"); color: Colours.fgDim; font: Tokens.font.body.small }
            Segment {
                controlled: true
                model: ["CPU", "GPU", I18n.t("Hottest")]
                current: Math.max(0, fan.srcKeys.indexOf(fan.st.src))
                onPicked: i => fan.change({ src: fan.srcKeys[i] })
            }
        }

        CurveEditor {
            visible: fan.mode === 2
            Layout.fillWidth: true
            points: fan.st.curve ?? []
            smoothCurve: fan.st.smooth ?? true
            liveTemp: fan.info?.followsTemp ?? NaN
            onEdited: pts => fan.change({ curve: pts })
            onSmoothPicked: v => fan.change({ smooth: v })
        }

        Stepper {
            visible: fan.mode === 2
            Layout.fillWidth: true
            label: I18n.t("Slow-down delay")
            value: fan.st.hyst ?? 0
            from: 0
            to: 10
            unit: "°C"
            onMoved: v => fan.change({ hyst: v })
        }
    }
}
