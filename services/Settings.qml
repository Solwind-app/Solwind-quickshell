pragma Singleton
import Quickshell
import QtQuick
import Solwind

// The app's settings. solwindd owns ~/.config/solwind/settings.json (two programs writing one file would lose changes);
// the fans' and the keyboard's are in their own services.
Singleton {
    id: root

    readonly property var d: Solwind.daemon

    readonly property bool notify: d.NotifyEnabled || !Solwind.connected         // notifications at all
    readonly property bool notifyProfile: d.NotifyProfile || !Solwind.connected  // a profile changed from a terminal
    readonly property bool tray: d.TrayEnabled                                   // (off without solwindd: its actions all need it)
    readonly property string language: d.SavedLanguage                           // "tr" | "en" | "" (follow the system language)

    function setNotify(on) { Daemon.send("daemon", "SetNotify", ["enabled", on]) }
    function setNotifyProfile(on) { Daemon.send("daemon", "SetNotify", ["profile", on]) }
    function setTray(on) { Daemon.send("daemon", "SetUi", ["tray", on]) }
    function setLanguage(l) { Daemon.send("daemon", "SetLanguage", [l]) }
}
