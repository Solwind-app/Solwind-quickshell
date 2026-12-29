pragma Singleton
import Quickshell
import QtQuick
import Solwind

// The keyboard light: solwindd's /solwind/Keyboard (docs/DBUS.md in Solwind's repository) and the page's changes to it.
// solwindd finds the light, writes it, runs the effects (also with no window open), keeps every value in its range and
// says why the light can't be changed.
Singleton {
    id: root

    readonly property var k: Solwind.keyboard

    // ---------- what was found ----------
    readonly property string backend: k.Backend                      // "" (none) | led-rgb | hp-zoned | hp-rgbzones | led-mono | openrgb
    readonly property bool available: k.Available
    readonly property bool ready: k.Ready                            // first read finished?
    readonly property bool canWrite: k.WriteBlocked.code === ""      // it can be changed now
    readonly property string name: k.Name                            // e.g. hp::kbd_backlight
    readonly property string driver: k.Driver                        // kernel driver of the light, e.g. hp-wmi
    readonly property var dmi: k.Dmi                                 // { vendor, product, family, board }
    readonly property var notes: k.Notes                             // legion-usb, rog-usb, hp-none, no-plugin
    readonly property bool rgb: k.Rgb
    readonly property bool hasBrightness: k.HasBrightness
    readonly property bool effectsAllowed: k.EffectsAllowed          // software effects (only where tested)
    readonly property bool writable: k.Writable                      // the write permission
    readonly property string ruleAt: k.RuleAt                        // the permission rule: etc | lib | ""
    readonly property bool ruleLegacy: k.RuleLegacy                  // an older, less strict rule is installed
    readonly property bool permBusy: k.PermBusy
    readonly property string error: k.Error

    // ---------- the state ----------
    readonly property int maxBrightness: k.MaxBrightness || 255
    readonly property int brightness: k.Brightness
    // The chosen colour at full intensity, unrounded (the wheel's marker follows it)
    readonly property color color: k.ColorF.length === 3 ? Qt.rgba(k.ColorF[0], k.ColorF[1], k.ColorF[2], 1) : "white"
    readonly property string effect: k.Effect || "static"            // static | breathing | cycle
    readonly property string source: k.Source || "single"            // single | multi | theme (here Caelestia's)
    readonly property var colors: k.Colors                           // "#rrggbb", 1..6
    readonly property real speed: k.Speed                            // 0 slow .. 1 fast
    readonly property real period: k.Period                          // one breath / one colour (s)
    readonly property real minLevel: k.MinLevel                      // lowest breathing level (0..1)
    readonly property real maxLevel: k.MaxLevel
    readonly property int themeCount: k.ThemeCount                   // how many of the theme's colours (3..6)
    readonly property var themeColors: k.ThemeColors                 // as the effect uses them
    readonly property int cycleIndex: k.CycleIndex                   // the colour the effect shows now
    // false: `color` is only the default, the light's own can't be read back and none was chosen (API 7). An older
    // solwindd has no such property, and the module then says false: not asked there
    readonly property bool colorKnown: Solwind.daemon.ApiVersion >= 7 ? k.ColorKnown ?? true : true
    // A light with several zones (API 6; Solwind's QML module before it has no such properties). No names: one colour
    readonly property var zoneNames: k.ZoneNames ?? []               // left | wasd | center | middle | right | "" (unknown)
    readonly property var zoneColors: k.ZoneColors ?? []             // "#RRGGBB" per name; empty: every zone has `color`

    // ---------- changes ----------
    function refresh() { Daemon.send("keyboard", "Refresh") }
    function setBrightness(b) { Daemon.send("keyboard", "SetBrightnessRaw", [b]) }    // in the light's own steps
    // A colour, or a "#rrggbb" string (the presets). The wheel's colour goes over as it is, with all its digits
    function setColor(c) {
        if (typeof c === "string") Daemon.send("keyboard", "SetColor", [c])
        else Daemon.send("keyboard", "SetColorF", [c.r, c.g, c.b])
    }
    function setZoneColors(list) { Daemon.send("keyboard", "SetZoneColors", [list]) }   // all of them at once
    function setEffect(e) { Daemon.send("keyboard", "SetEffect", [e]) }
    function setSource(s) { Daemon.send("keyboard", "SetSource", [s]) }
    function setThemeCount(n) { Daemon.send("keyboard", "SetThemeCount", [n]) }
    function setColors(list) { Daemon.send("keyboard", "SetColors", [list]) }
    function setSpeed(v) { Daemon.send("keyboard", "SetSpeedF", [v]) }
    function setRange(lo, hi) { Daemon.send("keyboard", "SetRangeF", [lo, hi]) }      // (one passing the other pushes it along)
    function grantPermission() { Daemon.send("keyboard", "GrantPermission") }
    function revokePermission() { Daemon.send("keyboard", "RevokePermission") }

    // ---------- the theme's colours ----------
    // solwindd knows no desktop: whoever has the theme's colours gives them (SetThemeColors), here Caelestia's. It keeps
    // them for its next start and works out itself which of them an effect shows; the same ones again change nothing.
    readonly property var palette: Daemon.connected && !Daemon.versionMismatch ? Scheme.palette : []
    onPaletteChanged: if (palette.length > 0) Daemon.send("keyboard", "SetThemeColors", [palette])
    // An effect shows them now: somebody has to tell the next ones (shell.qml)
    readonly property bool followsTheme: source === "theme" && effect !== "static"

    // ---------- texts ----------
    readonly property string kindText: k.KindText
    readonly property string supportText: k.SupportText
    function noteText(n) { return k.NoteTexts[notes.indexOf(n)] ?? n }
    function hex(c) {
        const h = x => ("0" + Math.round(x * 255).toString(16)).slice(-2)
        return ("#" + h(c.r) + h(c.g) + h(c.b)).toUpperCase()
    }
}
