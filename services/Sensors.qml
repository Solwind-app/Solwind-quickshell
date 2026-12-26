pragma Singleton
import Quickshell
import QtQuick
import Solwind

// CPU / GPU / iGPU temperatures, read by solwindd (while the fan page is open, Solwind drives fans or notifications are on)
Singleton {
    id: root

    readonly property var s: Solwind.sensors

    // The fan page is open (bound in shell.qml): the daemon reads the sensors meanwhile
    property bool active: false
    onActiveChanged: Solwind.watch("fans", active)
    Component.onCompleted: Solwind.watch("fans", active)

    // [{ label, model, extra, value (°C or NaN), usage (% or NaN), note }] for the temperature tiles
    readonly property var readings: s.Readings.map(r => ({
        label: r.label, model: r.model, extra: r.threads !== "" ? I18n.t("%1 threads").arg(r.threads) : "", value: r.value, usage: r.usage,
        note: r.note === "asleep" ? I18n.t("Asleep") : r.note === "error" ? I18n.t("Read error") : r.note === "nosensor" ? I18n.t("No sensor") : ""
    }))
    readonly property real gpu: s.Gpu                    // NaN when asleep / absent
    readonly property bool hasGpu: s.HasGpu
}
