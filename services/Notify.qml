pragma Singleton
import Quickshell
import QtQuick

// Desktop notifications (notify-send -> notification server; with Caelestia, Caelestia's notifications)
Singleton {
    id: root
    readonly property bool enabled: Settings.notify       // master switch

    // urgency: "low" | "normal" | "critical". always: sent even with notifications turned off (only for a warning the
    // user can't see anywhere else and needs to act on)
    function send(title, body, urgency, icon, always) {
        if (!enabled && !always) return
        Quickshell.execDetached(["notify-send", "-a", "Solwind", "-u", urgency || "normal",
                                 "-i", icon || "dialog-information", title, body || ""])
    }
}
