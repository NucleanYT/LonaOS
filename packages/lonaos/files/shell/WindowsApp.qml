//@ pragma UseQApplication
//@ pragma AppId lona-windows
// The little window that comes up when you open a Windows program: it asks once, gets things ready, or says what went wrong.
// lona-windows opens it, and does all the work.
import Quickshell
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: app
    readonly property string tool: "/usr/lib/lonaos/lona-windows"
    readonly property string file: Quickshell.env("LONA_FILE") ?? ""
    readonly property string name: file.slice(file.lastIndexOf("/") + 1)
    readonly property string folder: file.slice(0, file.lastIndexOf("/")).replace(new RegExp("^" + (Quickshell.env("HOME") ?? "?").replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + "(?=/|$)"), "Home") || "/"
    property string now: Quickshell.env("LONA_WIN") || "ask"     // off, getting, ask, prepare, failed
    property string why: Quickshell.env("LONA_WHY") ?? ""
    property bool live: false
    property string size: ""

    Component.onCompleted: {
        SetHub.sh("[ -d /run/archiso ]", (o, c) => app.live = c === 0)
        SetHub.sh("du -h --apparent-size -- " + SetHub.quote(file) + " | cut -f1", o => app.size = o.trim().replace(/([KMG])$/, " $1B"))
        if (now === "prepare") prepare()
    }
    Connections { target: Quickshell; function onLastWindowClosed() { Qt.quit() } }

    function openIt(): void { Quickshell.execDetached([tool, "open", file]); Qt.quit() }
    function agree(): void { SetHub.sh(tool + " trust " + SetHub.quote(file) + "; " + tool + " status", o => { if (o.includes("ready")) app.openIt(); else app.prepare() }) }
    function prepare(): void {
        now = "prepare"
        SetHub.sh(tool + " prepare", (o, c) => { if (c === 0) app.openIt(); else { app.why = "Windows apps could not be made ready. Try it again, or use Start over in Settings, Windows apps."; app.now = "failed" } })
    }
    function getIt(): void { now = "getting"; SetHub.inTerminal("sudo " + tool + " add") }
    // the terminal works on its own, so look now and then whether it is done
    Timer { interval: 2500; repeat: true; running: app.now === "getting"; onTriggered: SetHub.sh(app.tool + " status", o => { if (app.now === "getting" && o.startsWith("on")) app.now = "ask" }) }

    readonly property var words: ({
        off: ["Windows apps are turned off", live ? "You can turn them on after installing LonaOS." : "LonaOS can open many programs made for Windows. Turning this on downloads about 210 MB and needs your password."],
        getting: ["Getting it", "Watch the terminal that opened. This window goes on by itself when it's done."],
        ask: ["Open " + name + "?", "A Windows app can read and change your files, so only open it if you trust where it came from."],
        prepare: ["Getting ready", "This happens the first time, and after some updates. It can take a minute."],
        failed: [name + " didn't open", why]
    })

    FloatingWindow {
        id: win
        title: "Windows apps"
        implicitWidth: 520; implicitHeight: body.implicitHeight + 60
        minimumSize: Qt.size(implicitWidth, implicitHeight); maximumSize: minimumSize     // always just as big as what is in it, also when that changes
        color: Theme.tone("#f5f5f7")
        ColumnLayout {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 30 }
            spacing: 18
            RowLayout {
                Layout.fillWidth: true; spacing: 20
                Image { Layout.alignment: Qt.AlignTop; sourceSize: Qt.size(144, 144); source: Quickshell.iconPath(app.name.toLowerCase().endsWith(".msi") ? "application-x-msi" : "application-x-ms-dos-executable", "application-x-executable"); Layout.preferredWidth: 68; Layout.preferredHeight: 68 }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 6
                    Label { Layout.fillWidth: true; text: app.words[app.now][0]; font { pixelSize: 20; weight: Font.Bold } wrapMode: Text.Wrap; elide: Text.ElideNone; maximumLineCount: 3 }
                    Label { Layout.fillWidth: true; text: app.words[app.now][1]; color: Theme.muted; wrapMode: Text.Wrap; elide: Text.ElideNone }
                }
            }
            SetGroup {
                visible: app.now === "ask"
                SetRow { text: "Folder"; Label { text: app.folder; color: Theme.muted; elide: Text.ElideMiddle; Layout.maximumWidth: 320 } }
                SetRow { text: "Size"; Label { text: app.size; color: Theme.muted } }
            }
            // moves while it's busy; it can't know how long it takes
            Rectangle {
                visible: app.now === "prepare" || app.now === "getting"
                Layout.fillWidth: true; implicitHeight: 8; radius: 4; color: Theme.tone("#dcdce1"); clip: true
                Rectangle { id: run; width: parent.width * 0.32; height: 8; radius: 4; color: Theme.ink; SequentialAnimation on x { running: run.visible && Theme.motion; loops: Animation.Infinite; NumberAnimation { from: 0; to: win.width - 60 - run.width; duration: 1100; easing.type: Easing.InOutCubic } NumberAnimation { to: 0; duration: 1100; easing.type: Easing.InOutCubic } } }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 10
                Item { Layout.fillWidth: true }
                SetButton { visible: app.now !== "prepare"; text: app.now === "ask" || app.now === "off" && !app.live ? "Cancel" : "Close"; onClicked: Qt.quit() }
                SetButton { visible: app.now === "failed"; text: "Try again"; onClicked: app.openIt() }
                SetButton { visible: app.now === "off" && !app.live; strong: true; text: "Turn on"; onClicked: app.getIt() }
                SetButton { visible: app.now === "ask"; strong: true; text: "Open"; onClicked: app.agree() }
            }
        }
    }
}
