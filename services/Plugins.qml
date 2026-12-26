pragma Singleton
import Quickshell
import QtQuick
import Solwind
import qs.utils

// The Plugins page's side: Solwind's plugin catalog and installing plugins, through solwind-plugin (next to solwindd,
// SOLWIND_LIB), as the user - the same as `solwind plugin ...`. solwindd never downloads or builds anything; it loads
// plugins when it starts, so after a change it has to be started again (restart()). Which catalog is used (the one that
// came with Solwind or a newer signed one) is solwind-plugin's too.
Singleton {
    id: root
    readonly property string tool: Quickshell.env("SOLWIND_LIB") ? Quickshell.env("SOLWIND_LIB") + "/solwind-plugin" : ""
    // [{ id, kind, description, tested, state, enabled, fits, needs: the Solwind it needs, "" if this one does }]
    // (solwind-plugin list --json)
    property var plugins: []
    property string catalogNote: ""          // why the list may not be the newest ("" if it is)
    property var others: []                  // installed, not in the catalog
    // The fan helper's plugins ([{ id, description }], /etc/solwind/plugins): solwindd asks them first for the fans, so
    // a fan plugin of the catalog entry's helperFirst doesn't drive them while that one finds its fans
    property var helper: []
    // What solwindd loaded when it started (D-Bus Plugins: [{ id, kind, file, format, used, ... }]): which one drives the
    // fans and the keyboard light now. A plugin installed since then isn't in it until solwindd starts again.
    readonly property var running: Solwind.daemon.Plugins
    readonly property string helperDir: "/etc/solwind/plugins/"
    function viaHelper(p) { return p.format === "json" && String(p.file).indexOf(helperDir) === 0 }
    // The running plugin of a catalog entry (the user's folder; the fan helper's plugin of the same id is another one)
    function runningOf(id) { return running.find(p => p.id === id && !viaHelper(p)) }
    property bool loaded: false
    property string loadError: ""
    property string busyId: ""               // the plugin an action runs for
    readonly property bool busy: busyId !== ""
    property string message: ""              // the last action's result (its last lines)
    property bool messageError: false
    property bool changed: false             // something was installed or removed: solwindd has to start again

    function run(args, done) {
        cmd.go(["env", "SOLWIND_LANG=" + I18n.lang, root.tool].concat(args), done)
    }
    function refresh() {
        if (!tool) { loaded = true; loadError = I18n.t("solwind-plugin isn't there (open the window with the solwind-quickshell command)"); return }
        lister.go(["env", "SOLWIND_LANG=" + I18n.lang, root.tool, "list", "--json"], (code, out, err) => {
            root.loaded = true
            try {
                const d = JSON.parse(out)
                root.plugins = d.plugins || []
                root.others = d.others || []
                root.helper = d.helper || []
                root.catalogNote = d.catalog?.note ?? ""
                root.loadError = code === 0 ? "" : (err || out).trim()
            } catch (e) {
                root.loadError = (err || out).trim() || I18n.t("The plugin list couldn't be read")
            }
        })
    }
    function act(id, args) {
        if (busy) return
        busyId = id
        message = ""
        run(args, (code, out, err) => {
            const lines = (out + err).trim().split("\n").filter(l => l.trim() !== "")
            root.messageError = code !== 0
            root.message = lines.slice(-12).join("\n")
            if (code === 0) root.changed = true
            root.busyId = ""
            root.refresh()
        })
    }
    function install(id) { act(id, ["install", id]) }
    function remove(id) { act(id, ["remove", id]) }
    function setEnabled(id, on) { act(id, [on ? "enable" : "disable", id]) }
    // solwindd loads plugins when it starts: the service again, and this window back once it is up (both go: the
    // window app is part of the service). Run outside the service, so it isn't stopped with it.
    readonly property bool canRestart: Autostart.ours
    property bool restarting: false
    function restart() {
        if (!canRestart || restarting) return
        restarting = true
        restarter.go(["systemd-run", "--user", "--quiet", "--collect", "sh", "-c",
                      'systemctl --user restart solwind.service && sleep 2 && exec "$0" open',
                      Quickshell.env("SOLWIND_SELF") || "solwind"], code => { if (code !== 0) root.restarting = false })
    }

    Cmd { id: cmd; timeout: 1800000 }
    Cmd { id: lister; timeout: 30000 }
    Cmd { id: restarter; timeout: 10000 }
}
