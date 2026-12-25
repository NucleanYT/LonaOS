//@ pragma UseQApplication
//@ pragma AppId lona-installer
// Install LonaOS: asks a few things, shows exactly what will happen, and then lets lona-install do it.
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: app
    readonly property bool demo: Quickshell.env("LONA_DEMO") !== null && Quickshell.env("LONA_DEMO") !== ""
    readonly property string tool: "/usr/lib/lonaos/lona-install"
    readonly property var steps: ["Language", "Disk", "You", "Second desktop", "Windows apps", "Check", "Install"]
    property int step: demo ? Number(Quickshell.env("LONA_DEMO")) || 0 : 0

    // ---------- the answers
    property string language: "en_US.UTF-8"
    property var layouts: ["us"]
    property string zone: ""
    property string disk: ""            // path of the picked disk
    property string way: ""             // "disk" or "beside"
    property string fullName: ""
    property string user: ""
    property string computer: "lona"
    property string password: ""
    property string again: ""
    property bool autologin: false
    property string desktop: ""
    property bool windows: false        // open .exe files, with Wine
    property bool sure: false

    // ---------- what there is
    property bool uefi: true
    property var disks: null            // null while looking
    property var zones: []
    property bool online: false
    readonly property var picked: (disks ?? []).find(d => d.path === disk) ?? null
    readonly property var languages: [
        ["en_US.UTF-8", "English (US)", "us", "America/New_York"], ["en_GB.UTF-8", "English (UK)", "gb", "Europe/London"], ["el_GR.UTF-8", "Ελληνικά", "gr", "Europe/Athens"],
        ["de_DE.UTF-8", "Deutsch", "de", "Europe/Berlin"], ["fr_FR.UTF-8", "Français", "fr", "Europe/Paris"], ["es_ES.UTF-8", "Español", "es", "Europe/Madrid"],
        ["it_IT.UTF-8", "Italiano", "it", "Europe/Rome"], ["pt_PT.UTF-8", "Português", "pt", "Europe/Lisbon"], ["pt_BR.UTF-8", "Português (Brasil)", "br", "America/Sao_Paulo"],
        ["nl_NL.UTF-8", "Nederlands", "us", "Europe/Amsterdam"], ["sv_SE.UTF-8", "Svenska", "se", "Europe/Stockholm"], ["nb_NO.UTF-8", "Norsk", "no", "Europe/Oslo"],
        ["da_DK.UTF-8", "Dansk", "dk", "Europe/Copenhagen"], ["fi_FI.UTF-8", "Suomi", "fi", "Europe/Helsinki"], ["pl_PL.UTF-8", "Polski", "pl", "Europe/Warsaw"],
        ["cs_CZ.UTF-8", "Čeština", "cz", "Europe/Prague"], ["hu_HU.UTF-8", "Magyar", "hu", "Europe/Budapest"], ["ro_RO.UTF-8", "Română", "ro", "Europe/Bucharest"],
        ["bg_BG.UTF-8", "Български", "bg", "Europe/Sofia"], ["sr_RS.UTF-8", "Српски", "rs", "Europe/Belgrade"], ["hr_HR.UTF-8", "Hrvatski", "hr", "Europe/Zagreb"],
        ["ru_RU.UTF-8", "Русский", "ru", "Europe/Moscow"], ["uk_UA.UTF-8", "Українська", "ua", "Europe/Kyiv"], ["tr_TR.UTF-8", "Türkçe", "tr", "Europe/Istanbul"]
    ]
    readonly property var desktopList: [
        ["", "No, just LoDE", "You can add one later in Settings"],
        ["kde", "KDE Plasma", "Looks like Windows, with loads of settings"],
        ["gnome", "GNOME", "Simple and modern"],
        ["cinnamon", "Cinnamon", "Classic, like Linux Mint"],
        ["xfce", "XFCE", "Very light, good for old computers"]
    ]
    function size(b: real): string { return b >= 1e12 ? (b / 1e12).toFixed(1) + " TB" : Math.round(b / 1e9) + " GB" }
    function speak(l: string): void {
        const x = languages.find(i => i[0] === l); language = l
        layouts = x[2] === "us" || x[2] === "gb" ? [x[2]] : ["de", "fr", "es", "it", "pt", "br", "se", "no", "dk", "fi", "pl", "cz", "hu", "ro", "hr", "tr"].includes(x[2]) ? [x[2]] : ["us", x[2]]
        zone = x[3]
    }
    Component.onCompleted: { look(); if (demo && step > 0) { speak("el_GR.UTF-8"); fullName = "Alex"; user = "alex"; password = again = "example"; } }
    function look(): void {
        disks = null
        SetHub.sh(demo ? "cat /tmp/disks.json" : "sudo -n " + tool + " disks", (o, c) => {
            try { const a = JSON.parse(o); uefi = a.uefi; disks = a.disks } catch (e) { disks = [] }
            if (picked && picked.problem || !picked) { disk = ""; way = "" }
            if (demo && step > 1 && disks.length) { disk = disks[0].path; way = "disk" }
        })
        SetHub.sh("timedatectl list-timezones", o => app.zones = o.split("\n").map(x => x.trim()).filter(x => x))
        SetHub.sh("curl -fsI --max-time 8 https://geo.mirror.pkgbuild.com/ >/dev/null", (o, c) => app.online = c === 0)
    }
    function pick(d: string, w: string): void { disk = d; way = w; sure = false }
    function shortName(n: string): string { return n.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().replace(/[^a-z0-9]/g, "").replace(/^[0-9]+/, "").slice(0, 20) }

    // why "Next" can't be pressed yet; empty when it can
    readonly property string missing: {
        if (step === 0) return zone ? "" : "Pick your language and time zone"
        if (step === 1) return picked && way ? "" : "Pick where LonaOS goes"
        if (step === 2) return !user ? "Type your name" : !/^[a-z_][a-z0-9_-]{0,30}$/.test(user) || ["root", "lona", "greeter", "nobody"].includes(user) ? "That user name can't be used" : !/^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$/.test(computer) ? "That computer name can't be used" : password.length < 4 ? "Pick a password of 4 or more characters" : password !== again ? "The two passwords are different" : ""
        if (step === 3) return desktop && !online ? "A second desktop needs internet" : ""
        if (step === 4) return windows && !online ? "Windows apps need internet" : ""
        if (step === 5) return way === "disk" && !sure ? "Confirm that the disk may be erased" : ""
        return "-"
    }

    // ---------- installing
    property real part: 0
    property string doing: "Starting"
    property string trouble: ""
    property string note: ""
    property bool finished: false
    readonly property bool working: step === 6 && !finished && !trouble
    function start(): void {
        step = 6; part = 0; trouble = ""; finished = false
        if (demo) { demoRun.start(); return }
        work.running = true
    }
    Timer { id: demoRun; interval: 120; repeat: true; onTriggered: { app.part = Math.min(1, app.part + 0.01); app.doing = app.part < 0.6 ? "Copying LonaOS" : "Making it start"; if (app.part >= 1) { stop(); app.finished = true } } }
    Process {
        id: work
        command: ["sudo", "-n", app.tool, "run"]
        stdinEnabled: true
        onStarted: {
            write(JSON.stringify({ way: app.way, disk: app.disk, id: app.picked.id, language: app.language, layouts: app.layouts, zone: app.zone, name: app.fullName, user: app.user,
                computer: app.computer, password: app.password, autologin: app.autologin, desktop: app.desktop, windows: app.windows }) + "\n")
            stdinEnabled = false        // that was everything
            app.password = app.again = ""
        }
        stdout: SplitParser {
            onRead: line => {
                try {
                    const m = JSON.parse(line)
                    if (m.part !== undefined) app.part = m.part
                    if (m.text) app.doing = m.text
                    if (m.error) app.trouble = m.error
                    if (m.done) { app.note = m.note ?? ""; app.finished = true }
                } catch (e) {}
            }
        }
        onExited: code => { if (!app.finished && !app.trouble) app.trouble = "The installer stopped without a reason. Look in /var/log/lona-install.log." }
    }
    // no sleeping in the middle of it
    Process { running: app.working && !app.demo; command: ["systemd-inhibit", "--what=sleep:idle:handle-lid-switch:shutdown", "--who=LonaOS", "--why=Installing", "sleep", "infinity"] }
    Connections { target: Quickshell; function onLastWindowClosed() { if (!app.working) Qt.quit() } }

    component Pickable: Rectangle {        // a big choice with a round mark
        id: pk
        property string title
        property string hint
        property string glyph: ""
        property bool on
        property bool can: true
        property bool danger: false
        signal clicked
        Layout.fillWidth: true
        implicitHeight: Math.max(62, pw.implicitHeight + 26); radius: 18
        opacity: can ? 1 : 0.55
        color: can && pm.containsMouse && !on ? Theme.tone("#f0f0f3") : Theme.tone("white")
        border { width: on ? 2 : 1; color: on ? Theme.ink : Theme.tone("#e0e0e5") }
        Rectangle {
            id: ring
            x: 20; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 10
            color: pk.on ? Theme.ink : Theme.tone("white"); border { width: 1.5; color: pk.on ? Theme.ink : Theme.tone("#c4c4c9") }
            Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: "white"; visible: pk.on }
        }
        ColumnLayout {
            id: pw
            anchors { left: ring.right; leftMargin: 16; right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            spacing: 3
            Label { text: pk.title; font.weight: Font.DemiBold; Layout.fillWidth: true }
            Label { visible: text !== ""; text: pk.hint; color: pk.danger && pk.on ? "#b3261e" : Theme.muted; font.pixelSize: 13; Layout.fillWidth: true; wrapMode: Text.Wrap; elide: Text.ElideNone }
        }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; enabled: pk.can; cursorShape: Qt.PointingHandCursor; onClicked: pk.clicked() }
    }

    FloatingWindow {
        id: win
        title: "Install LonaOS"
        readonly property var scr: Quickshell.screens[0]
        implicitWidth: Math.min(940, (scr?.width ?? 1280) - 60); implicitHeight: Math.min(680, (scr?.height ?? 800) - 90)
        minimumSize: Qt.size(720, 460)
        color: Theme.tone("#f5f5f7")
        // closing it halfway through an install would leave half a system
        onVisibleChanged: if (!visible && app.working) visible = true

        // ---------- the steps ----------
        Rectangle {
            id: side
            width: 230; height: parent.height; color: Theme.tone("#ececf0")
            ColumnLayout {
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14; topMargin: 22 }
                spacing: 3
                RowLayout {
                    Layout.leftMargin: 8; Layout.bottomMargin: 16; spacing: 11
                    Image { sourceSize: Qt.size(60, 60); source: Theme.asset("lonaos.svg"); Layout.preferredWidth: 30; Layout.preferredHeight: 30 }
                    Label { text: "Install LonaOS"; font.pixelSize: 17; font.weight: Font.Bold }
                }
                Item {
                    Layout.fillWidth: true; implicitHeight: app.steps.length * 43
                    Rectangle { y: at.value; width: parent.width; height: 40; radius: 12; color: Theme.tone("white"); border { width: 1; color: Theme.tone("#dcdce1") } SpringPx { id: at; target: app.step * 43; response: 0.36; damping: 1 } }
                    Repeater {
                        model: app.steps
                        Item {
                            required property int index
                            required property string modelData
                            readonly property bool past: index < app.step
                            y: index * 43; width: parent.width; height: 40
                            Rectangle {
                                x: 12; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; radius: 11
                                color: parent.past || index === app.step ? Theme.ink : Theme.tone("#dcdce1")
                                Label { anchors.centerIn: parent; text: parent.parent.past ? "✓" : index + 1; font { pixelSize: 11; weight: Font.Bold } color: parent.parent.past || index === app.step ? Theme.tone("white") : Theme.muted }
                            }
                            Label { x: 46; anchors.verticalCenter: parent.verticalCenter; text: modelData; font.weight: index === app.step ? Font.DemiBold : Font.Normal; color: index > app.step ? Theme.muted : Theme.ink }
                            MouseArea { anchors.fill: parent; enabled: parent.past && app.step < 6; cursorShape: Qt.PointingHandCursor; onClicked: app.step = index }
                        }
                    }
                }
            }
        }

        // ---------- the page ----------
        Flickable {
            id: scroll
            anchors { left: side.right; right: parent.right; top: parent.top; bottom: foot.top }
            contentHeight: page.implicitHeight + 50
            clip: true; boundsBehavior: Flickable.StopAtBounds
            Connections { target: app; function onStepChanged() { scroll.contentY = 0; rise.jump(0); rise.target = 1; if (Theme.motion) rise.running = true; else rise.jump(1) } }
            Spring { id: rise; target: 1; response: 0.4; damping: 1 }
            SmoothWheel { flick: scroll }
            ColumnLayout {
                id: page
                x: 34; y: 28 + 12 * (1 - rise.value); width: scroll.width - 68; spacing: 14
                opacity: Math.min(1, rise.value * 1.4)

                // 1
                ColumnLayout {
                    visible: app.step === 0; Layout.fillWidth: true; spacing: 14
                    SetTitle { text: "Hello!" }
                    SetNote { text: "This puts LonaOS on your computer. Nothing changes until you press Install at the end." }
                    SetGroup {
                        SetPick { text: "Language"; hint: "Also sets how dates and numbers look"; options: app.languages.map(l => [l[0], l[1]]); value: app.language; onPicked: v => app.speak(v) }
                        SetPick {
                            text: "Keyboard"; hint: app.layouts.length > 1 ? "Switch between them with Alt + Shift" : ""
                            options: Object.keys(SetHub.layoutNames).filter(k => k !== "ara").map(k => [k, SetHub.layoutNames[k]])
                            value: app.layouts[app.layouts.length - 1]
                            onPicked: v => app.layouts = ["us", "gb", "de", "fr", "es", "it", "pt", "br", "se", "no", "dk", "fi", "pl", "cz", "hu", "ro", "hr", "tr", "nl"].includes(v) ? [v] : ["us", v]
                        }
                        SetPick { text: "Time zone"; options: (app.zones.length ? app.zones : app.zone ? [app.zone] : []).map(z => [z, z.replace(/_/g, " ").replace(/\//g, " / ")]); value: app.zone; none: "Choose" ; onPicked: v => app.zone = v }
                    }
                }

                // 2
                ColumnLayout {
                    visible: app.step === 1; Layout.fillWidth: true; spacing: 14
                    SetTitle { text: "Where should it go?" }
                    SetNote { visible: app.disks === null; text: "Looking for disks…" }
                    SetNote { visible: app.disks !== null && !app.disks.length; text: "No disk was found. If this computer has one, it may be set to RAID or Intel RST in its own settings (UEFI); LonaOS needs AHCI or NVMe." }
                    Repeater {
                        model: app.disks ?? []
                        ColumnLayout {
                            id: dk
                            required property var modelData
                            readonly property var d: modelData
                            Layout.fillWidth: true; Layout.bottomMargin: 10; spacing: 8
                            RowLayout {
                                Layout.fillWidth: true; Layout.leftMargin: 4; spacing: 8
                                Label { text: dk.d.name; font.weight: Font.DemiBold }
                                Label { text: app.size(dk.d.size) + (dk.d.usb ? " · USB" : "") + " · " + dk.d.path; color: Theme.muted; font.pixelSize: 13; Layout.fillWidth: true }
                            }
                            // what is on it now, to scale
                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: 34; radius: 12; color: Theme.tone("#e5e5ea"); clip: true
                                Row {
                                    anchors.fill: parent; spacing: 2
                                    Repeater {
                                        model: dk.d.parts
                                        Rectangle {
                                            required property var modelData
                                            required property int index
                                            width: Math.max(6, (parent.width - dk.d.parts.length * 2) * modelData.size / dk.d.size); height: parent.height; radius: 10
                                            color: [Theme.tone("#c4c4c9"), Theme.tone("#b8b8bd"), Theme.tone("#d2d2d7")][index % 3]
                                            Label { anchors { fill: parent; leftMargin: 10; rightMargin: 6 } text: parent.width > 60 ? parent.modelData.what : ""; font.pixelSize: 12 }
                                        }
                                    }
                                }
                                Label { visible: !dk.d.parts.length; anchors.centerIn: parent; text: "Empty"; color: Theme.muted; font.pixelSize: 12 }
                            }
                            SetNote { visible: dk.d.problem !== ""; text: dk.d.problem; color: "#b3261e" }
                            Pickable {
                                visible: !dk.d.problem
                                title: dk.d.windows ? "Next to Windows" : "Next to what is on it"
                                can: dk.d.piece !== null
                                hint: can ? "Uses the " + app.size(dk.d.room) + " that nothing uses yet. Everything that is on the disk stays." : dk.d.whyNot
                                on: app.disk === dk.d.path && app.way === "beside"
                                onClicked: app.pick(dk.d.path, "beside")
                            }
                            Pickable {
                                visible: !dk.d.problem
                                title: "Use the whole disk"; danger: dk.d.parts.length > 0
                                hint: dk.d.parts.length ? "Erases everything on it" + (dk.d.windows ? ", also Windows and its files" : "") + "." : "The disk looks empty."
                                on: app.disk === dk.d.path && app.way === "disk"
                                onClicked: app.pick(dk.d.path, "disk")
                            }
                        }
                    }
                    SetButton { text: "Look again"; onClicked: app.look() }
                }

                // 3
                ColumnLayout {
                    visible: app.step === 2; Layout.fillWidth: true; spacing: 14
                    SetTitle { text: "Who are you?" }
                    SetGroup {
                        SetRow { text: "Your name"; SetField { implicitWidth: 260; text: app.fullName; placeholder: "Shown on the login screen"; onTextChanged: { if (text !== app.fullName) { const auto = app.user === app.shortName(app.fullName); app.fullName = text; if (auto) app.user = app.shortName(text) } } } }
                        SetRow { text: "User name"; hint: "Small letters and numbers"; SetField { implicitWidth: 260; text: app.user; onTextChanged: app.user = text } }
                        SetRow { text: "Computer name"; SetField { implicitWidth: 260; text: app.computer; onTextChanged: app.computer = text } }
                    }
                    SetGroup {
                        SetRow { text: "Password"; hint: "Also asked for updates and changes to the system"; SetField { implicitWidth: 260; secret: true; text: app.password; onTextChanged: app.password = text } }
                        SetRow { text: "Password again"; SetField { implicitWidth: 260; secret: true; text: app.again; onTextChanged: app.again = text } }
                        SetRow { text: "Log in by itself"; hint: "No password when the computer starts. Only if nobody else can use it."; SetToggle { on: app.autologin; onFlipped: v => app.autologin = v } }
                    }
                    SetNote { text: "Don't forget the password. Without it you can't get in, and nobody can look it up for you." }
                }

                // 4
                ColumnLayout {
                    visible: app.step === 3; Layout.fillWidth: true; spacing: 10
                    SetTitle { text: "Want a second desktop too?" }
                    SetNote { Layout.bottomMargin: 4; text: "LoDE is always there. With a second one, you pick on the login screen which to use. Your files and apps are the same in both." }
                    Repeater {
                        model: app.desktopList
                        Pickable { required property var modelData; title: modelData[1]; hint: modelData[2]; on: app.desktop === modelData[0]; can: modelData[0] === "" || app.online; onClicked: app.desktop = modelData[0] }
                    }
                    SetNote { visible: !app.online; text: "The others are downloaded, and there is no internet right now. Connect with Win + A and press Look again, or add one later in Settings." }
                    SetButton { visible: !app.online; text: "Look again"; onClicked: app.look() }
                }

                // 5
                ColumnLayout {
                    visible: app.step === 4; Layout.fillWidth: true; spacing: 10
                    SetTitle { text: "Want to open Windows apps?" }
                    SetNote { Layout.bottomMargin: 4; text: "LonaOS can open many programs made for Windows, like .exe and .msi files, with a double-click. It's your choice, and you can change it later in Settings." }
                    Pickable { title: "No"; hint: "Keeps LonaOS small. You can turn it on later in Settings"; on: !app.windows; onClicked: app.windows = false }
                    Pickable { title: "Yes, open Windows apps"; hint: "Downloads about 210 MB, and takes about 1.5 GB on the disk"; on: app.windows; can: app.online; onClicked: app.windows = true }
                    SetNote { visible: app.online; text: "Not everything works: games with anti-cheat, programs with their own drivers and the newest Office usually don't." }
                    SetNote { visible: !app.online; text: "This is downloaded, and there is no internet right now. Connect with Win + A and press Look again, or turn it on later in Settings." }
                    SetButton { visible: !app.online; text: "Look again"; onClicked: app.look() }
                }

                // 6
                ColumnLayout {
                    visible: app.step === 5; Layout.fillWidth: true; spacing: 14
                    SetTitle { text: "Is this right?" }
                    SetGroup {
                        SetRow { text: "Disk"; Label { text: app.picked ? app.picked.name + ", " + app.size(app.picked.size) : ""; color: Theme.muted } }
                        SetRow {
                            text: "What happens to it"
                            // everything that is lost, by name
                            hint: app.way !== "disk" ? "" : app.picked?.parts.length ? "Gone after this: " + app.picked.parts.map(p => p.what + " " + (p.size >= 1e9 ? app.size(p.size) : Math.round(p.size / 1e6) + " MB")).join(", ") : "The disk looks empty now"
                            Label { text: app.way === "disk" ? "Everything on it is erased" : "LonaOS goes in the " + app.size(app.picked?.room ?? 0) + " of unused space"; color: app.way === "disk" ? "#b3261e" : Theme.muted; font.weight: app.way === "disk" ? Font.DemiBold : Font.Normal }
                        }
                        SetRow { text: "You"; Label { text: (app.fullName || app.user) + " (" + app.user + ") on " + app.computer; color: Theme.muted } }
                        SetRow { text: "Language and time"; Label { text: (app.languages.find(l => l[0] === app.language) ?? ["", ""])[1] + ", " + app.zone.replace(/_/g, " "); color: Theme.muted } }
                        SetRow { text: "Second desktop"; Label { text: (app.desktopList.find(d => d[0] === app.desktop) ?? ["", ""])[1]; color: Theme.muted } }
                        SetRow { text: "Windows apps"; Label { text: app.windows ? "Yes" : "No"; color: Theme.muted } }
                    }
                    Pickable {
                        visible: app.way === "disk"; danger: (app.picked?.parts.length ?? 0) > 0
                        title: "Yes, erase " + (app.picked ? app.picked.name + " (" + app.size(app.picked.size) + ")" : "")
                        hint: app.picked?.parts.length ? "Files on it can't be brought back." : "The disk looks empty now."
                        on: app.sure; onClicked: app.sure = !app.sure
                    }
                    SetNote { visible: app.way === "beside" && (app.picked?.windows ?? false); text: "If Windows uses BitLocker, have its recovery key ready: Windows may ask for it once, because the start-up menu changes. You can find it at account.microsoft.com/devices/recoverykey." }
                }

                // 7
                ColumnLayout {
                    visible: app.step === 6; Layout.fillWidth: true; spacing: 14
                    Image { Layout.topMargin: 40; Layout.alignment: Qt.AlignHCenter; sourceSize: Qt.size(192, 192); source: Theme.asset("lonaos.svg"); Layout.preferredWidth: 88; Layout.preferredHeight: 88 }
                    SetTitle { Layout.topMargin: 10; Layout.alignment: Qt.AlignHCenter; text: app.trouble ? "It didn't work" : app.finished ? "LonaOS is installed" : "Installing LonaOS" }
                    Rectangle {
                        visible: app.working
                        Layout.alignment: Qt.AlignHCenter; implicitWidth: Math.min(420, page.width); implicitHeight: 8; radius: 4; color: Theme.tone("#dcdce1")
                        Rectangle { width: Math.max(8, parent.width * bar.value); height: 8; radius: 4; color: Theme.ink; Spring { id: bar; target: app.part; response: 0.6; damping: 1 } }
                    }
                    SetNote {
                        horizontalAlignment: Text.AlignHCenter
                        text: app.trouble ? app.trouble : app.finished ? (app.note || "Restart, and take the USB stick out when the screen goes black.") : app.doing + "…"
                        color: app.trouble ? "#b3261e" : Theme.muted
                    }
                    RowLayout {
                        visible: !app.working; Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 8; spacing: 10
                        SetButton { visible: app.finished; strong: true; text: "Restart now"; onClicked: Quickshell.execDetached(["systemctl", "reboot"]) }
                        SetButton { visible: app.finished; text: "Keep trying LonaOS"; onClicked: Qt.quit() }
                        SetButton { visible: app.trouble !== ""; strong: true; text: "Go back"; onClicked: { app.look(); app.pick("", ""); app.step = 1 } }
                        SetButton { visible: app.trouble !== ""; text: "Show details"; onClicked: SetHub.inTerminal("sudo tail -n 60 /var/log/lona-install.log") }
                    }
                }
            }
        }

        // ---------- back and next ----------
        Rectangle {
            id: foot
            anchors { left: side.right; right: parent.right; bottom: parent.bottom }
            height: app.step < 6 ? 66 : 0; visible: height > 0; color: Theme.tone("#f5f5f7")
            Rectangle { width: parent.width; height: 1; color: Theme.tone("#e0e0e5") }
            RowLayout {
                anchors { fill: parent; leftMargin: 34; rightMargin: 24 }
                spacing: 10
                Label { Layout.fillWidth: true; text: app.missing === "-" ? "" : app.missing; color: Theme.muted; font.pixelSize: 13 }
                SetButton { visible: app.step > 0; text: "Back"; onClicked: app.step-- }
                SetButton { strong: true; enabled: app.missing === ""; text: app.step === 5 ? "Install" : "Next"; onClicked: app.step === 5 ? app.start() : app.step++ }
            }
        }
    }
}
