//@ pragma UseQApplication
// The LonaOS login screen. greetd starts it; it asks who you are, and greetd then starts the desktop you picked.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: app
    readonly property bool demo: Quickshell.env("LONA_DEMO") === "1"
    property var people: []             // [user, full name]
    property var desktops: []           // { id, name, command, x11, desktop }
    property int who: 0
    property int into: 0
    property string wrong: ""
    property bool busy: false
    readonly property var person: people[who] ?? ["", ""]
    readonly property var desktop: desktops[into] ?? null

    // who logged in last, and into which desktop
    FileView {
        id: memoryFile; path: (Quickshell.env("XDG_STATE_HOME") || "/tmp") + "/last.json"; printErrors: false; blockLoading: true; atomicWrites: true
        JsonAdapter { id: last; property string user: ""; property string desktop: "lode" }
    }
    Process {
        running: true
        command: ["sh", "-c", app.demo ? "printf 'P\\talex\\tAlex\\nP\\tsam\\tSam\\nD\\tlode\\tLoDE\\tlode-session\\t0\\tLoDE;Hyprland\\nD\\tplasma\\tPlasma (Wayland)\\tstartplasma\\t0\\tKDE\\n'" : `
            awk -F: '$3 >= 1000 && $3 < 60000 && $7 !~ /(nologin|false)$/ { split($5, g, ","); print "P\\t" $1 "\\t" (g[1] == "" ? $1 : g[1]) }' /etc/passwd
            for f in /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do
                [ -f "$f" ] || continue
                id=$(basename "$f" .desktop); case "$id" in hyprland*) continue ;; esac      # LoDE is Hyprland already
                grep -qiE '^(Hidden|NoDisplay)=true' "$f" && continue
                x=0; case "$f" in */xsessions/*) x=1; command -v startx >/dev/null || continue ;; esac
                get() { sed -n "s/^$1=//p" "$f" | head -1; }
                try=$(get TryExec); [ -z "$try" ] || command -v "$try" >/dev/null || continue
                printf 'D\\t%s\\t%s\\t%s\\t%s\\t%s\\n' "$id" "$(get Name)" "$(get Exec)" $x "$(get DesktopNames)"
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = [], d = []
                for (const l of text.split("\n")) {
                    const w = l.split("\t")
                    if (w[0] === "P") p.push([w[1], w[2]])
                    else if (w[0] === "D" && !d.some(x => x.name === w[2] && x.x11 === (w[4] === "1"))) d.push({ id: w[1], name: w[2], command: w[3], x11: w[4] === "1", desktop: (w[5] || "").split(";").filter(x => x).join(":") })
                }
                // the same desktop twice (Wayland and X11): say which is which
                for (const x of d) if (x.x11 && d.some(y => !y.x11 && y.name === x.name)) x.name += " (X11)"
                d.sort((a, b) => (b.id === "lode") - (a.id === "lode"))
                app.people = p; app.desktops = d
                app.who = Math.max(0, p.findIndex(x => x[0] === last.user))
                app.into = Math.max(0, d.findIndex(x => x.id === last.desktop))
            }
        }
    }

    property string secret: ""
    property string said: ""
    function login(password: string): void {
        if (busy || !person[0] || !desktop) return
        wrong = ""; said = ""; busy = true; secret = password
        if (demo) { demoWait.start(); return }
        Greetd.createSession(person[0])
    }
    // (after a wrong password Quickshell also cancels the session, and greetd grumbles about that; wait until that is over)
    function failed(why: string): void { if (!busy || calm.running) return; calm.start(); secret = ""; wrong = why || said || "That password isn't right. Try again."; said = ""; shake.restart() }
    Timer { id: calm; interval: 500; onTriggered: app.busy = false }
    Timer { id: demoWait; interval: 900; onTriggered: app.failed("") }
    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) { if (responseRequired) { const s = app.secret; app.secret = ""; Greetd.respond(s) } else if (message) app.said += (app.said ? " " : "") + message.trim() }        // such as: too many tries, wait a moment
        function onAuthFailure(message) { app.failed("") }
        function onError(error) { app.failed("Something went wrong: " + error) }
        function onReadyToLaunch() {
            last.user = app.person[0]; last.desktop = app.desktop.id; memoryFile.writeAdapter()
            const d = app.desktop, words = d.command.match(/"[^"]*"|\S+/g).map(w => w.replace(/^"|"$/g, "")).filter(w => !/^%[a-zA-Z]$/.test(w))
            const run = d.x11 ? ["startx", "/usr/bin/env", ...words, "--", "-keeptty", "vt1"] : words
            Greetd.launch(run, ["XDG_SESSION_TYPE=" + (d.x11 ? "x11" : "wayland"), "XDG_CURRENT_DESKTOP=" + d.desktop, "XDG_SESSION_DESKTOP=" + d.id, "DESKTOP_SESSION=" + d.id], true)
        }
    }
    property real push: 0
    SequentialAnimation { id: shake; loops: 1
        NumberAnimation { target: app; property: "push"; to: 9; duration: 60 } NumberAnimation { target: app; property: "push"; to: -7; duration: 80 }
        NumberAnimation { target: app; property: "push"; to: 4; duration: 80 } NumberAnimation { target: app; property: "push"; to: 0; duration: 80 } }

    component Round: Rectangle {
        id: rb
        property string pic
        property string hint
        signal clicked
        implicitWidth: 44; implicitHeight: 44; radius: 22; color: rm.containsMouse ? "#40ffffff" : "#24ffffff"
        Behavior on color { ColorAnimation { duration: 160 } }
        Image { anchors.centerIn: parent; width: 20; height: 20; sourceSize: Qt.size(40, 40); source: Qt.resolvedUrl("assets/" + rb.pic) }
        MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: rb.clicked() }
        Label { visible: rm.containsMouse; anchors { bottom: parent.top; bottomMargin: 8; horizontalCenter: parent.horizontalCenter } text: rb.hint; color: "#ffffff"; font.pixelSize: 12; elide: Text.ElideNone }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            readonly property bool main: modelData === Quickshell.screens[0]
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "lona-greeter"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            color: "black"
            Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: Qt.resolvedUrl("assets/wallpapers/night.jpg"); asynchronous: true; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 500 } } }
            Rectangle { anchors.fill: parent; color: "#59000000" }

            // the time
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Column {
                visible: win.main
                anchors { top: parent.top; topMargin: parent.height * 0.1; horizontalCenter: parent.horizontalCenter }
                spacing: 2
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale().toString(clock.date, Qt.locale().timeFormat(Locale.ShortFormat)); color: "#ffffff"; font { pixelSize: 76; weight: Font.DemiBold } }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale().toString(clock.date, "dddd d MMMM"); color: "#d8d8dd"; font.pixelSize: 18 }
            }

            // who, and the password
            Rectangle {
                id: card
                visible: win.main
                width: 360; height: inside.implicitHeight + 56; radius: 28
                x: (parent.width - width) / 2 + app.push; y: parent.height * 0.4
                color: "#e61c1c1f"; border { width: 1; color: "#26ffffff" }
                ColumnLayout {
                    id: inside
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 28 }
                    spacing: 12
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter; implicitWidth: 76; implicitHeight: 76; radius: 38; color: "#ffffff"
                        Label { anchors.centerIn: parent; text: (app.person[1] || "?").charAt(0).toUpperCase(); color: "#1d1d1f"; font { pixelSize: 32; weight: Font.DemiBold } }
                    }
                    Label { Layout.alignment: Qt.AlignHCenter; text: app.person[1] || "No users yet"; color: "#ffffff"; font { pixelSize: 20; weight: Font.DemiBold } }
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 44; radius: 22; color: "#33ffffff"; border { width: pass.activeFocus ? 2 : 1; color: pass.activeFocus ? "#ffffff" : "#40ffffff" }
                        opacity: app.busy ? 0.6 : 1
                        TextInput {
                            id: pass
                            anchors { fill: parent; leftMargin: 18; rightMargin: 48 }
                            verticalAlignment: TextInput.AlignVCenter; clip: true; echoMode: TextInput.Password; enabled: !app.busy; focus: true
                            color: "#ffffff"; selectionColor: "#ffffff"; selectedTextColor: "#1d1d1f"; font { family: Theme.font; pixelSize: 15 }
                            onAccepted: { app.login(text); text = "" }
                            onEnabledChanged: if (enabled) forceActiveFocus()
                            Component.onCompleted: if (win.main) forceActiveFocus()
                            Label { visible: !pass.text; anchors.fill: parent; text: app.busy ? "Checking…" : "Password"; color: "#b8b8bd"; font.pixelSize: 15 }
                        }
                        Rectangle {
                            anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter }
                            width: 34; height: 34; radius: 17; color: go.containsMouse ? "#ffffff" : "#e0e0e5"; visible: !app.busy
                            Image { anchors.centerIn: parent; width: 16; height: 16; sourceSize: Qt.size(32, 32); source: Qt.resolvedUrl("assets/chevron.svg") }
                            MouseArea { id: go; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { app.login(pass.text); pass.text = "" } }
                        }
                    }
                    Label { Layout.fillWidth: true; visible: app.wrong !== ""; text: app.wrong; color: "#ffb4ab"; font.pixelSize: 13; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; elide: Text.ElideNone }
                    // other people on this computer
                    Flow {
                        visible: app.people.length > 1; Layout.fillWidth: true; Layout.topMargin: 4; spacing: 8
                        Repeater {
                            model: app.people
                            Rectangle {
                                id: other
                                required property var modelData
                                required property int index
                                readonly property bool on: app.who === index
                                width: on2.implicitWidth + 26; height: 30; radius: 15; color: on ? "#ffffff" : om.containsMouse ? "#40ffffff" : "#24ffffff"
                                Label { id: on2; anchors.centerIn: parent; text: other.modelData[1]; font.pixelSize: 13; color: other.on ? "#1d1d1f" : "#ffffff" }
                                MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; onClicked: { app.who = other.index; app.wrong = ""; pass.text = ""; pass.forceActiveFocus() } }
                            }
                        }
                    }
                }
            }

            // which desktop, when there is more than one
            Row {
                visible: win.main && app.desktops.length > 1
                anchors { left: parent.left; bottom: parent.bottom; margins: 28 }
                spacing: 8
                Repeater {
                    model: app.desktops
                    Rectangle {
                        id: desk
                        required property var modelData
                        required property int index
                        readonly property bool on: app.into === index
                        width: dn.implicitWidth + 32; height: 38; radius: 19; color: on ? "#ffffff" : dm.containsMouse ? "#40ffffff" : "#24ffffff"
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Label { id: dn; anchors.centerIn: parent; text: desk.modelData.name; font { pixelSize: 13; weight: Font.DemiBold } color: desk.on ? "#1d1d1f" : "#ffffff"; elide: Text.ElideNone }
                        MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { app.into = desk.index; pass.forceActiveFocus() } }
                    }
                }
            }
            Row {
                visible: win.main
                anchors { right: parent.right; bottom: parent.bottom; margins: 28 }
                spacing: 10
                Round { pic: "restart-light.svg"; hint: "Restart"; onClicked: Quickshell.execDetached(["systemctl", "reboot"]) }
                Round { pic: "power-light.svg"; hint: "Shut down"; onClicked: Quickshell.execDetached(["systemctl", "poweroff"]) }
            }
        }
    }
}
