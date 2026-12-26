pragma Singleton
import Quickshell
import QtQuick
import Solwind

// The fans and their driver's service, as the pages know them: solwindd's /solwind/Fans (docs/DBUS.md in Solwind's
// repository) and the actions on it. Empty while solwindd doesn't run.
Singleton {
    id: root

    readonly property var f: Solwind.fans

    // The fan plugin solwindd loaded (none is installed with Solwind); NBFC's service and configs only with one that has them
    readonly property bool noPlugin: Solwind.connected && f.Plugin === ""
    readonly property bool hasService: f.HasService
    readonly property bool canSetSpeeds: f.CanSetSpeeds || !Solwind.connected
    // The fans can be changed now; if not, why (in the user's language)
    readonly property bool canWrite: f.WriteBlocked.code === ""
    readonly property string whyNot: f.WriteBlocked.reason
    readonly property bool running: f.Running
    readonly property bool readOnly: f.ReadOnly
    readonly property string configId: f.ConfigId
    readonly property string fileConfigId: f.FileConfigId            // selected in /etc/nbfc/nbfc.json
    readonly property bool noConfig: f.NoConfig
    readonly property bool configPending: f.ConfigPending            // selected, but NBFC runs the old one until it restarts
    readonly property var fans: f.Fans                               // [{ id, name, state, current, rpm, temp, followsTemp, ... }]
    readonly property real temp: f.Temp
    readonly property bool bootEnabled: f.BootEnabled
    readonly property var configs: f.Configs
    readonly property string message: f.Message
    readonly property bool messageError: f.MessageError

    // At this temperature fans in Fixed/Curve mode go to 100%
    readonly property real safety: f.Safety
    function setSafety(v) { Daemon.send("fans", "SetSafety", [v]) }

    // The selected config's threshold table per fan: [{ points: [{t, s}], hyst } | null] (null: none in the config)
    readonly property var configCurves: f.ConfigCurves.map(c => c.points ? c : null)
    // Where the config list came from (the folders, or `nbfc config -l`), as the config card shows it
    readonly property string configNote: {
        const l = f.ConfigList
        const fromDirs = l.fromDirs ?? 0, fromCli = l.fromCli ?? 0, code = l.cliCode ?? -1
        const cli = code < 0 ? "" : code === 0 ? (fromCli === 0 ? I18n.t("nbfc config -l returned nothing") : "")
                  : I18n.t("nbfc config -l failed (code %1): %2").arg(code).arg(l.cliLine ?? "")
        const from = fromDirs > 0 ? " (" + l.dirs.join(", ") + ")" : fromCli > 0 ? " (nbfc config -l)" : ""
        return (configs.length > 0 ? I18n.t("%1 configs").arg(configs.length) + from : I18n.t("Could not get the list"))
             + (fromDirs === 0 && fromCli === 0 ? " · " + I18n.t("only the selected config is known, no config folder found") : "")
             + (cli !== "" && fromDirs === 0 ? " · " + cli : "")
    }
    // Configs `nbfc config -r` names for this laptop: set by recommend() only, so a new window starts empty
    property var recommended: []
    function recommend() {
        Daemon.send("fans", "Recommend", [], r => {
            if (r.ok && r.values[0]) root.recommended = r.values[1]
            else if (!r.ok) console.warn("[solwind] fans.Recommend: " + r.error)
        })
    }

    function startService() { Daemon.send("fans", "StartService") }
    function stopService() { Daemon.send("fans", "StopService") }
    function restartService() { Daemon.send("fans", "RestartService") }
    function setReadOnly(v) { Daemon.send("fans", "SetReadOnly", [v]) }
    function setBoot(v) { Daemon.send("fans", "SetBoot", [v]) }
    function applyConfig(name) { Daemon.send("fans", "ApplyConfig", [name]) }

    // ---------- max fan ----------
    readonly property double boostUntil: f.BoostUntil                // 0 off, -1 until turned off, else the end (ms)
    readonly property bool boosting: boostUntil !== 0
    readonly property string boostBlocked: f.BoostBlocked            // why it can't be turned on now ("" = it can)
    function setBoost(minutes, back) { Daemon.send("fans", "SetBoost", [minutes], back) }

    // ---------- the graph: the last 10 minutes ----------
    readonly property var history: Solwind.history                   // [{ t: ms, cpu: °C, gpu: °C|NaN, fan: % (average) }]
    readonly property int historyMs: 600000

    // ---------- the window (solwindd reads faster while one is open) ----------
    property bool uiVisible: true             // is the window open (bound in shell.qml)
    onUiVisibleChanged: Solwind.watch("window", uiVisible)
    Component.onCompleted: Solwind.watch("window", uiVisible)

    // Quit completely: solwindd gives the fans back and leaves the keyboard light on its static colour, then quits; this
    // process ends once it is gone, so `solwind-quickshell quit` returns only after the hand-back. At most 25 s (the
    // daemon's own limit is 20 s).
    property bool quitting: false
    function releaseAndQuit() {
        if (quitting) return
        quitting = true
        if (!Solwind.connected) { Qt.quit(); return }
        quitWait.start()
        Daemon.send("daemon", "Quit", [], r => { if (!r.ok) Qt.quit() })
    }
    Timer { id: quitWait; interval: 25000; onTriggered: { console.warn("[solwind] solwindd didn't quit within 25 s"); Qt.quit() } }
    Connections {
        target: Solwind
        function onConnectedChanged() { if (!Solwind.connected && root.quitting) Qt.quit() }
    }
}
