// Revolt - SDDM login screen (Qt 6). Minimal, in the style of Revolt's GRUB: the Revolt logo on the right, one
// column of text on the left - clock, user, password; session and power at the bottom like GRUB's key hints.
// Only QtQuick: no extra QML modules needed. Colours and fonts: theme.conf.
import QtQuick

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#0a0a10"

    readonly property color accent: config.accent || "#d946ef"
    readonly property color accent2: config.accent2 || "#22d3ee"
    readonly property color textColor: config.text || "#f0f0f5"
    readonly property color subtext: config.subtext || "#8f8aa3"
    readonly property color errorColor: config.error || "#f87171"
    readonly property string fontFamily: config.font || "monospace"
    readonly property real u: Math.max(0.6, Math.min(width / 1920, height / 1080))   // scale for smaller screens

    // users and sessions copied out of SDDM's models (their roles are easiest to read in delegates)
    ListModel { id: users }
    ListModel { id: sessions }
    property int userIndex: 0
    property int sessionIndex: 0
    readonly property string userName: users.count > 0 ? users.get(userIndex).name : ""
    readonly property string userReal: users.count > 0 ? users.get(userIndex).real : ""
    readonly property string sessionName: sessions.count > 0 ? sessions.get(sessionIndex).name : ""
    property bool busy: false

    Repeater {
        model: userModel
        delegate: Item {
            required property int index
            required property string name
            required property string realName
            Component.onCompleted: {
                users.append({ name: name, real: realName });
                if (name === userModel.lastUser) root.userIndex = users.count - 1;
            }
        }
    }
    Repeater {
        model: sessionModel
        delegate: Item {
            required property int index
            required property string name
            Component.onCompleted: {
                sessions.append({ name: name, idx: index });
                if (index === sessionModel.lastIndex) root.sessionIndex = sessions.count - 1;
            }
        }
    }

    function login() {
        if (root.busy || root.userName === "") return;
        root.busy = true;
        message.text = "";
        sddm.login(root.userName, password.text, sessions.count > 0 ? sessions.get(root.sessionIndex).idx : 0);
    }
    function cycleUser(d) {
        if (users.count < 2) return;
        root.userIndex = (root.userIndex + d + users.count) % users.count;
        password.text = "";
        password.forceActiveFocus();
    }
    function cycleSession(d) {
        if (sessions.count < 2) return;
        root.sessionIndex = (root.sessionIndex + d + sessions.count) % sessions.count;
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false;
            password.text = "";
            message.text = "Wrong password";
            shake.restart();
            password.forceActiveFocus();
        }
        function onLoginSucceeded() { message.text = ""; }
    }

    Image {
        anchors.fill: parent
        source: config.background || "background.png"
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        smooth: true
    }

    // ---------------------------------------------------------------- the column
    Column {
        id: column
        x: parent.width * 0.06
        y: parent.height * 0.26
        width: Math.min(parent.width * 0.42, 720 * root.u)
        spacing: 0

        Text {
            id: clock
            text: Qt.formatTime(new Date(), config.clockFormat || "hh:mm")
            color: root.textColor
            font.family: root.fontFamily
            font.pixelSize: 96 * root.u
            font.weight: Font.Light
            Timer {
                interval: 1000; running: true; repeat: true
                onTriggered: {
                    clock.text = Qt.formatTime(new Date(), config.clockFormat || "hh:mm");
                    date.text = Qt.formatDate(new Date(), config.dateFormat || "dddd, d MMMM");
                }
            }
        }
        Text {
            id: date
            text: Qt.formatDate(new Date(), config.dateFormat || "dddd, d MMMM")
            color: root.accent2
            font.family: root.fontFamily
            font.pixelSize: 22 * root.u
            font.letterSpacing: 1
        }

        Item { width: 1; height: 72 * root.u }

        // user: < name >  (arrows only with more than one user)
        Row {
            spacing: 14 * root.u
            Text {
                visible: users.count > 1
                text: "‹"
                color: userPrev.containsMouse ? root.textColor : root.subtext
                font.family: root.fontFamily
                font.pixelSize: 30 * root.u
                MouseArea { id: userPrev; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; onClicked: root.cycleUser(-1) }
            }
            Text {
                text: root.userName
                color: root.textColor
                font.family: root.fontFamily
                font.pixelSize: 30 * root.u
                font.weight: Font.DemiBold
            }
            Text {
                visible: users.count > 1
                text: "›"
                color: userNext.containsMouse ? root.textColor : root.subtext
                font.family: root.fontFamily
                font.pixelSize: 30 * root.u
                MouseArea { id: userNext; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; onClicked: root.cycleUser(1) }
            }
        }
        Text {
            visible: root.userReal !== "" && root.userReal !== root.userName
            text: root.userReal
            color: root.subtext
            font.family: root.fontFamily
            font.pixelSize: 16 * root.u
        }

        Item { width: 1; height: 22 * root.u }

        // password: a line, no box
        Item {
            id: field
            width: column.width * 0.8
            height: 52 * root.u
            transform: Translate { id: shakeX; x: 0 }

            TextInput {
                id: password
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                echoMode: TextInput.Password
                passwordCharacter: "•"
                color: root.textColor
                selectionColor: root.accent
                font.family: root.fontFamily
                font.pixelSize: 26 * root.u
                font.letterSpacing: 3
                focus: true
                clip: true
                enabled: !root.busy
                cursorDelegate: Rectangle { width: 2; color: root.accent2; visible: password.activeFocus }
                onAccepted: root.login()
                Keys.onUpPressed: root.cycleUser(-1)
                Keys.onDownPressed: root.cycleUser(1)
                Keys.onEscapePressed: { text = ""; message.text = ""; }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: password.text === ""
                text: root.busy ? "logging in ..." : "password"
                color: root.subtext
                font.family: root.fontFamily
                font.pixelSize: 22 * root.u
            }
            Rectangle {   // the underline: grey, magenta while typing
                anchors.bottom: parent.bottom
                width: parent.width
                height: password.activeFocus ? 2 : 1
                color: password.activeFocus ? root.accent : root.subtext
                opacity: password.activeFocus ? 1 : 0.6
                Behavior on color { ColorAnimation { duration: 180 } }
            }
            Text {   // Enter
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "↵"
                visible: password.text !== ""
                color: enter.containsMouse ? root.accent2 : root.subtext
                font.family: root.fontFamily
                font.pixelSize: 24 * root.u
                MouseArea { id: enter; anchors.fill: parent; anchors.margins: -10; hoverEnabled: true; onClicked: root.login() }
            }
        }

        SequentialAnimation {
            id: shake
            NumberAnimation { target: shakeX; property: "x"; to: -14; duration: 50 }
            NumberAnimation { target: shakeX; property: "x"; to: 12; duration: 70 }
            NumberAnimation { target: shakeX; property: "x"; to: -8; duration: 60 }
            NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 60 }
        }

        Item { width: 1; height: 14 * root.u }
        Text {
            id: message
            text: ""
            color: root.errorColor
            font.family: root.fontFamily
            font.pixelSize: 18 * root.u
        }
        Text {
            visible: typeof keyboard !== "undefined" && keyboard.capsLock
            text: "Caps Lock is on"
            color: root.accent2
            font.family: root.fontFamily
            font.pixelSize: 16 * root.u
        }
    }

    // ---------------------------------------------------------------- bottom row, like GRUB's key hints
    Row {
        x: parent.width * 0.06
        y: parent.height * 0.92
        spacing: 40 * root.u

        Row {
            spacing: 10 * root.u
            Text { text: "session"; color: root.subtext; font.family: root.fontFamily; font.pixelSize: 16 * root.u }
            Text {
                text: "‹ " + root.sessionName + " ›"
                color: sess.containsMouse ? root.textColor : root.accent2
                font.family: root.fontFamily
                font.pixelSize: 16 * root.u
                MouseArea {
                    id: sess; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => root.cycleSession(mouse.button === Qt.RightButton ? -1 : 1)
                }
            }
        }

        Repeater {
            model: [
                { label: "suspend", can: sddm.canSuspend, act: () => sddm.suspend() },
                { label: "reboot", can: sddm.canReboot, act: () => sddm.reboot() },
                { label: "power off", can: sddm.canPowerOff, act: () => sddm.powerOff() }
            ]
            delegate: Text {
                required property var modelData
                visible: modelData.can
                text: modelData.label
                color: pa.containsMouse ? root.textColor : root.subtext
                font.family: root.fontFamily
                font.pixelSize: 16 * root.u
                MouseArea { id: pa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; onClicked: parent.modelData.act() }
            }
        }
    }

    Component.onCompleted: password.forceActiveFocus()
}
