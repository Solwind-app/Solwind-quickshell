pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import Solwind

// The way to solwindd. It reads the sensors, drives the fans and the keyboard light, sends the notifications and owns
// settings.json; the services next to this one only give its state (Solwind's QML module) the names the pages use, and
// send it what the user changes. Without it nothing is driven, and the window says so.
Singleton {
    id: root

    readonly property bool connected: Solwind.connected
    // Which versions run: solwindd's, and this window's (a program of its own, installed apart)
    readonly property string version: Solwind.daemon.Version
    readonly property string windowVersion: versionFile.text().trim()
    FileView { id: versionFile; path: Quickshell.shellPath("VERSION"); blockLoading: true }
    // This window needs solwindd's D-Bus API 3 (Solwind 1.2.0; docs/DBUS.md "Versions" in Solwind's repository). An
    // older one still runs after Solwind was updated (then: solwind restart), or Solwind itself is older (its QML module
    // too, which has no send() then: update Solwind)
    readonly property int needApi: 3
    readonly property bool oldModule: typeof Solwind.send !== "function"
    readonly property bool versionMismatch: connected && (oldModule || Solwind.daemon.ApiVersion < needApi)
    readonly property string versionText: oldModule ? I18n.t("Solwind is too old: update it") : I18n.t("Updated: restart Solwind")
    onVersionMismatchChanged: if (versionMismatch)
        console.warn("[solwind] solwindd " + Solwind.daemon.Version + " has D-Bus API " + Solwind.daemon.ApiVersion + ", this window needs "
                     + needApi + ": restart Solwind (solwind restart), or update it")
    readonly property string downText: I18n.t("Solwind's background service (solwindd) is not running")

    // Calls a method; nothing waits for the answer. back (optional): called with { ok, value, values, error, errorName }.
    // A refusal without it is only logged: the state shows what happened.
    function send(object, method, args, back) {
        if (oldModule) {
            console.warn("[solwind] " + object + "." + method + ": " + versionText)
            if (back) back({ ok: false, error: versionText, errorName: "" })
        } else if (back) Solwind.send(object, method, args ?? [], back)
        else Solwind.send(object, method, args ?? [])
    }
    Connections {
        target: Solwind
        ignoreUnknownSignals: true               // (an old module has no refused())
        function onRefused(method, error) { console.warn("[solwind] " + method + ": " + error) }
    }
}
