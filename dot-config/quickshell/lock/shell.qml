pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland

ShellRoot {
    id: root

    readonly property string username: String(Quickshell.env("USER") || "user")
    readonly property string themeName: Theme.themeNames[Theme.current] || Theme.current
    property string pendingPassword: ""
    property string errorText: ""
    property bool busy: false
    property bool unlocking: false
    property int clearCounter: 0
    property real phase: 0
    property string hostname: ""

    SystemClock { id: clock; precision: SystemClock.Seconds }

    Timer {
        interval: 40
        repeat: true
        running: !root.unlocking
        onTriggered: root.phase = (root.phase + 0.040) % 1000
    }

    Process {
        id: hostnameProcess
        command: ["/bin/hostname"]
        running: true
        stdout: StdioCollector { id: hostnameOutput }
        onExited: {
            const text = hostnameOutput.text.trim()
            if (text.length > 0) root.hostname = text
        }
    }

    PamContext {
        id: pam
        user: root.username
        config: "login"

        onResponseRequiredChanged: {
            if (!responseRequired)
                return
            const password = root.pendingPassword
            root.pendingPassword = ""
            if (password.length > 0)
                pam.respond(password)
            else
                pam.abort()
        }

        onCompleted: result => {
            root.busy = false
            if (result === PamResult.Success) {
                root.errorText = ""
                root.pendingPassword = ""
                root.unlocking = true
                lock.locked = false
                unlockQuit.restart()
                return
            }
            root.pendingPassword = ""
            if (result === PamResult.MaxTries)
                root.errorText = "Too many attempts"
            else if (result === PamResult.Error)
                root.errorText = "Authentication error"
            else
                root.errorText = "Incorrect password"
            root.clearCounter++
        }

        onError: error => {
            root.busy = false
            root.pendingPassword = ""
            root.errorText = "Authentication unavailable"
            root.clearCounter++
        }
    }

    function submitPassword(value) {
        if (root.busy || root.unlocking)
            return
        const password = String(value || "")
        if (password.length === 0) {
            root.errorText = "Enter your password"
            return
        }
        root.errorText = ""
        root.pendingPassword = password
        root.busy = true
        if (!pam.start()) {
            root.busy = false
            root.pendingPassword = ""
            root.errorText = "Authentication unavailable"
            root.clearCounter++
        }
    }

    Timer {
        id: unlockQuit
        interval: 180
        onTriggered: Qt.quit()
    }

    WlSessionLock {
        id: lock
        locked: true

        surface: Component {
            WlSessionLockSurface {
                id: surface
                color: Theme.base

                readonly property real scale: Math.max(0.7, Math.min(width / 1920, height / 1080))

                Rectangle {
                    anchors.fill: parent
                    color: Theme.base
                }

                ShaderEffect {
                    anchors.fill: parent
                    property real uTime: root.phase
                    property vector2d uResolution: Qt.vector2d(surface.width, surface.height)
                    property color uBase: Theme.base
                    property color uSurface: Theme.surface
                    property color uText: Theme.text
                    property color uBlue: Theme.blue
                    property color uPurple: Theme.purple
                    property color uCyan: Theme.cyan
                    property color uGreen: Theme.green
                    property color uGold: Theme.gold
                    property color uLine: Theme.line
                    fragmentShader: Qt.resolvedUrl("metaball.qsb")
                }

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0, 0, 0, 0.24)
                }

                Repeater {
                    model: 11
                    delegate: Rectangle {
                        required property int index
                        x: surface.width * (index + 1) / 12
                        y: 0
                        width: 1
                        height: surface.height
                        color: Theme.line
                        opacity: 0.045
                    }
                }
                Repeater {
                    model: 6
                    delegate: Rectangle {
                        required property int index
                        x: 0
                        y: surface.height * (index + 1) / 7
                        width: surface.width
                        height: 1
                        color: Theme.line
                        opacity: 0.045
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: field.forceActiveFocus()
                }

                Row {
                    x: Math.round(surface.width * 0.055)
                    y: Math.round(32 * surface.scale)
                    spacing: Math.round(10 * surface.scale)
                    Rectangle {
                        width: Math.round(8 * surface.scale)
                        height: width
                        radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.unlocking ? Theme.green : Theme.cyan
                    }
                    Text {
                        text: (root.hostname ? root.hostname.toUpperCase() : "DESKTOP") + "  //  LOCKED"
                        font.family: Theme.font
                        font.pixelSize: Math.max(11, Math.round(13 * surface.scale))
                        font.letterSpacing: 2
                        color: Theme.muted
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: Math.round(surface.width * 0.055)
                    y: Math.round(32 * surface.scale)
                    text: root.unlocking ? "UNLOCKED" : (root.themeName.toUpperCase() + "  ·  SECURE LOCK")
                    font.family: Theme.font
                    font.pixelSize: Math.max(11, Math.round(13 * surface.scale))
                    font.letterSpacing: 2
                    color: root.unlocking ? Theme.green : Theme.cyan
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.round(surface.height * 0.15)
                    spacing: Math.round(4 * surface.scale)
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.formatTime(clock.date, "HH:mm")
                        font.family: Theme.font
                        font.pixelSize: Math.round(132 * surface.scale)
                        font.bold: true
                        color: Theme.text
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.formatDate(clock.date, "dddd, dd MMMM yyyy")
                        font.family: Theme.font
                        font.pixelSize: Math.round(22 * surface.scale)
                        font.letterSpacing: 1.5
                        color: Theme.text
                        opacity: 0.84
                    }
                }

                Rectangle {
                    id: authCard
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.round(surface.height * 0.50)
                    width: Math.min(surface.width - 48, Math.round(430 * surface.scale))
                    height: authColumn.implicitHeight + Math.round(44 * surface.scale)
                    radius: Math.round(18 * surface.scale)
                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.78)
                    border.width: 1
                    border.color: Theme.line

                    Column {
                        id: authColumn
                        x: Math.round(26 * surface.scale)
                        y: Math.round(22 * surface.scale)
                        width: parent.width - Math.round(52 * surface.scale)
                        spacing: Math.round(12 * surface.scale)

                        Row {
                            spacing: Math.round(10 * surface.scale)
                            Text {
                                text: "󰌾"
                                font.family: Theme.icons
                                font.pixelSize: Math.round(20 * surface.scale)
                                color: Theme.cyan
                            }
                            Text {
                                text: root.username
                                font.family: Theme.font
                                font.pixelSize: Math.round(17 * surface.scale)
                                font.bold: true
                                color: Theme.text
                            }
                        }

                        Text {
                            text: root.busy ? "Verifying password…" : "Enter password to unlock"
                            font.family: Theme.font
                            font.pixelSize: Math.round(13 * surface.scale)
                            color: Theme.muted
                        }

                        Rectangle {
                            width: parent.width
                            height: Math.round(44 * surface.scale)
                            radius: Math.round(11 * surface.scale)
                            color: Theme.base
                            border.width: 1
                            border.color: field.activeFocus ? Theme.blue : Theme.line

                            TextInput {
                                id: field
                                anchors.fill: parent
                                anchors.leftMargin: Math.round(14 * surface.scale)
                                anchors.rightMargin: Math.round(14 * surface.scale)
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                passwordCharacter: "•"
                                font.family: Theme.font
                                font.pixelSize: Math.round(16 * surface.scale)
                                color: Theme.text
                                selectionColor: Theme.blue
                                selectedTextColor: Theme.base
                                selectByMouse: false
                                clip: true
                                focus: true
                                enabled: !root.busy && !root.unlocking
                                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                                    | Qt.ImhHiddenText | Qt.ImhNoAutoUppercase
                                onAccepted: root.submitPassword(text)
                                onTextChanged: if (text.length > 0 && root.errorText !== "") root.errorText = ""
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: Math.round(14 * surface.scale)
                                anchors.verticalCenter: parent.verticalCenter
                                visible: field.text.length === 0
                                enabled: false
                                text: "Password"
                                font.family: Theme.font
                                font.pixelSize: Math.round(16 * surface.scale)
                                color: Theme.muted
                                opacity: 0.65
                            }
                        }

                        Row {
                            width: parent.width
                            spacing: Math.round(10 * surface.scale)

                            Rectangle {
                                height: Math.round(36 * surface.scale)
                                width: Math.round(104 * surface.scale)
                                radius: Math.round(10 * surface.scale)
                                color: unlockArea.containsMouse && !root.busy ? Theme.cyan : Theme.blue
                                opacity: root.busy ? 0.55 : 1

                                Text {
                                    anchors.centerIn: parent
                                    text: "Unlock"
                                    font.family: Theme.font
                                    font.pixelSize: Math.round(14 * surface.scale)
                                    font.bold: true
                                    color: Theme.base
                                }
                                MouseArea {
                                    id: unlockArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.busy && !root.unlocking
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.submitPassword(field.text)
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.errorText !== ""
                                    ? root.errorText
                                    : (root.busy ? "Checking…" : "Press Enter to unlock")
                                font.family: Theme.font
                                font.pixelSize: Math.round(12 * surface.scale)
                                color: root.errorText !== "" ? Theme.red : Theme.muted
                                elide: Text.ElideRight
                                width: parent.width - Math.round(114 * surface.scale)
                            }
                        }
                    }
                }

                Connections {
                    target: root
                    function onClearCounterChanged() {
                        field.text = ""
                        field.forceActiveFocus()
                    }
                }

                Component.onCompleted: field.forceActiveFocus()
                onVisibleChanged: if (visible) field.forceActiveFocus()
            }
        }
    }
}
