import Quickshell
import QtQuick

Item {
    id: w
    property real hue: 0              // 0..1, the state's colour
    property real sat: 0              // 0..1
    signal picked(real h, real s)
    // The marker is where the finger is while it drags and until the state had time to follow (as Slide)
    property bool held: false
    property point finger              // (hue, sat)
    readonly property real shownHue: held ? finger.x : hue
    readonly property real shownSat: held ? finger.y : sat
    Timer { id: settle; interval: 300; onTriggered: w.held = false }

    implicitWidth: 220
    implicitHeight: 220

    // The wheel is a pre-rendered image (assets/wheel.png; Canvas didn't render in this setup)
    Image {
        anchors.fill: parent
        source: Quickshell.shellPath("assets/wheel.png")
        smooth: true
        mipmap: true
    }

    Rectangle {
        readonly property real rad: w.width / 2
        width: 22; height: 22; radius: 11
        x: rad + Math.cos(w.shownHue * 2 * Math.PI) * w.shownSat * rad - width / 2
        y: rad + Math.sin(w.shownHue * 2 * Math.PI) * w.shownSat * rad - height / 2
        color: Qt.hsva(w.shownHue, w.shownSat, 1, 1)
        border { width: 3; color: "white" }
    }

    MouseArea {
        anchors.fill: parent
        preventStealing: true             // don't scroll the page while dragging
        cursorShape: Qt.CrossCursor
        function pick(m) {
            const r = width / 2
            const dx = m.x - r, dy = m.y - r
            w.finger = Qt.point((Math.atan2(dy, dx) / (2 * Math.PI) + 1) % 1, Math.min(1, Math.sqrt(dx * dx + dy * dy) / r))
            w.held = true
            w.picked(w.finger.x, w.finger.y)
        }
        onPressed: m => { settle.stop(); pick(m) }
        onReleased: settle.restart()
        onCanceled: settle.restart()
        onPositionChanged: m => pick(m)
    }
}
