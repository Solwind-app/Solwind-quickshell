pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Caelestia's colour scheme, ~/.local/state/caelestia/scheme.json (only read, followed when it changes). The window's
// colours (Colours) and the keyboard light's "theme" colours (Keyboard) come from it.
Singleton {
    id: root

    property var colours: ({})                // the scheme's keys -> "rrggbb", as in the file; {} until it was read
    property bool light: false
    // The theme in short, "#rrggbb": the primary colour first, then the others that can stand on their own. [] until read
    property var palette: []
    readonly property var paletteKeys: ["primary", "secondary", "tertiary",
        "mauve", "pink", "red", "maroon", "peach", "yellow", "green", "teal", "sky", "sapphire", "blue", "lavender", "flamingo", "rosewater"]

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/caelestia/scheme.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const s = JSON.parse(text())
            root.light = s.mode === "light"
            root.colours = s.colours
            // (without a primary colour there is no main one to begin with: the light keeps what it has)
            root.palette = s.colours.primary ? root.paletteKeys.filter(k => s.colours[k]).map(k => "#" + s.colours[k]) : []
        }
    }
}
