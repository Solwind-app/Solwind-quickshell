import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.utils

// "Problem?" section: creates the diagnostic report (Solwind's `solwind report`; the launcher gives its path,
// SOLWIND_CLI) and offers to open it. The report is a text file in the home folder; nothing is sent anywhere.
Group {
    id: g
    title: I18n.t("Problem?")

    property string file: ""                  // last report created
    property string error: ""                 // why the last one couldn't be
    property bool busy: false
    readonly property string issues: "https://github.com/Solwind-app/Solwind/issues"

    ButtonRow {
        icon: "bug_report"
        label: g.busy ? I18n.t("Creating…") : I18n.t("Create report")
        sub: I18n.t("Create a report with your system details and Solwind's recent logs, and attach it to a GitHub issue. It is saved as a text file in your home folder; nothing is sent anywhere. Personal names and paths are removed.")
        trailing: ""
        enabled: !g.busy
        onClicked: {
            g.busy = true
            g.error = ""
            cmd.go([Quickshell.env("SOLWIND_CLI") || "solwind", "report"], (code, out, err) => {
                g.busy = false
                const m = code === 0 ? out.match(/(\/\S*solwind-report-[0-9-]+\.txt)/) : null
                g.file = m ? m[1] : ""
                g.error = m ? "" : (err || out).trim() || I18n.t("solwind report ended with code %1").arg(code)
            })
        }
    }
    InfoRow {
        visible: g.error !== ""
        icon: "error"
        label: I18n.t("The report couldn't be created")
        sub: g.error
    }
    ButtonRow {
        visible: g.file !== ""
        icon: "description"
        label: I18n.t("Open report")
        sub: I18n.t("Saved: %1").arg(g.file)
        trailing: "open_in_new"
        onClicked: Qt.openUrlExternally("file://" + g.file)
    }
    ButtonRow {
        icon: "open_in_new"
        label: I18n.t("Report a problem")
        sub: g.issues
        trailing: "open_in_new"
        onClicked: Qt.openUrlExternally(g.issues)
    }

    Cmd { id: cmd }
}
