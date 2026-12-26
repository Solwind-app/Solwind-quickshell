pragma Singleton
import Quickshell
import QtQuick
import Solwind

// The fan settings and profiles. solwindd keeps them, checks them and applies them; a change names only what changes.
// A setting: { mode: 0 auto | 1 fixed | 2 curve, fixed: 0..1, curve: [{t,s}], smooth, src: cpu|gpu|max, hyst }
Singleton {
    id: root

    readonly property var f: Solwind.fans

    readonly property var fanSt: f.FanSettings           // per fan, in the order of Nbfc.fans
    readonly property var globalSt: f.Global             // what every fan runs by while globalOn
    readonly property bool globalOn: f.GlobalOn

    function change(id, fields) { Daemon.send("fans", "ChangeFan", [id, fields]) }
    function changeAll(fields) { Daemon.send("fans", "ChangeAllFans", [fields]) }
    function setGlobalOn(on) { Daemon.send("fans", "SetGlobalOn", [on]) }

    // ---------- profiles ----------
    readonly property var profiles: f.Profiles           // [{ name, label (in the user's language), builtin, icon }], built-ins first
    readonly property string active: f.ActiveProfile     // its name, "" = own settings
    readonly property string activeName: profiles.find(p => p.name === active)?.label ?? ""
    // A user profile may not take a name a built-in profile answers to (in any language, any case)
    function reservedName(n) { return f.ReservedNames.indexOf(n.trim().toLocaleLowerCase()) >= 0 }
    function apply(name) { Daemon.send("fans", "ApplyProfile", [name, false]) }   // (false: no notification, it was clicked here)
    function save(name) { Daemon.send("fans", "SaveProfile", [name]) }            // the current settings; it becomes the active one
    function remove(name) { Daemon.send("fans", "RemoveProfile", [name]) }
}
