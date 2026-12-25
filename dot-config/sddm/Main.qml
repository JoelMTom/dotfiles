import QtQuick 2.15

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: root.baseColor

    readonly property real ui: Math.max(0.65, Math.min(width / 1920, height / 1080))
    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property string iconFont: "JetBrainsMono Nerd Font Propo"
    readonly property color baseColor: config.baseColor || "#1a1b26"
    readonly property color surfaceColor: config.surfaceColor || "#24283b"
    readonly property color hoverColor: config.hoverColor || "#343b58"
    readonly property color lineColor: config.lineColor || "#414868"
    readonly property color textColor: config.textColor || "#c0caf5"
    readonly property color mutedColor: config.mutedColor || "#929bc4"
    readonly property color accentColor: config.accentColor || "#7aa2f7"
    readonly property color accentAltColor: config.accentAltColor || "#7dcfff"
    readonly property color greenColor: config.successColor || "#9ece6a"
    readonly property color errorColor: config.errorColor || "#f7768e"

    property string message: ""
    property bool messageIsError: false
    property bool busy: false
    property int sessionIndex: sessionModel ? sessionModel.lastIndex : 0
    property date now: new Date()

    function tryLogin() {
        if (root.busy)
            return
        if (userField.text.trim() === "") {
            root.message = "Enter your username"
            root.messageIsError = true
            userField.forceActiveFocus()
            return
        }
        if (passwordField.text === "") {
            root.message = "Enter your password"
            root.messageIsError = true
            passwordField.forceActiveFocus()
            return
        }
        root.message = ""
        root.messageIsError = false
        root.busy = true
        sddm.login(userField.text, passwordField.text, root.sessionIndex)
    }

    Component.onCompleted: {
        root.now = new Date()
        userField.text = userModel.lastUser || ""
        if (userField.text.length > 0)
            passwordField.forceActiveFocus()
        else
            userField.forceActiveFocus()
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Connections {
        target: sddm

        function onLoginFailed() {
            root.busy = false
            root.message = "Incorrect username or password"
            root.messageIsError = true
            passwordField.text = ""
            passwordField.forceActiveFocus()
        }

        function onLoginSucceeded() {
            root.busy = false
            root.message = ""
        }

        function onInformationMessage(message) {
            root.busy = false
            root.message = message
            root.messageIsError = true
        }
    }

    Image {
        anchors.fill: parent
        source: "background.png"
        fillMode: Image.PreserveAspectCrop
        smooth: true
        asynchronous: false
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Qt.rgba(root.baseColor.r, root.baseColor.g, root.baseColor.b, 0.20)
            }
            GradientStop {
                position: 0.55
                color: Qt.rgba(root.baseColor.r, root.baseColor.g, root.baseColor.b, 0.42)
            }
            GradientStop {
                position: 1.0
                color: Qt.rgba(root.baseColor.r, root.baseColor.g, root.baseColor.b, 0.78)
            }
        }
    }

    Repeater {
        model: 11
        delegate: Rectangle {
            required property int index
            x: root.width * (index + 1) / 12
            y: 0
            width: 1
            height: root.height
            color: root.lineColor
            opacity: 0.04
        }
    }
    Repeater {
        model: 6
        delegate: Rectangle {
            required property int index
            x: 0
            y: root.height * (index + 1) / 7
            width: root.width
            height: 1
            color: root.lineColor
            opacity: 0.04
        }
    }

    Row {
        x: Math.round(root.width * 0.055)
        y: Math.round(32 * root.ui)
        spacing: Math.round(10 * root.ui)

        Rectangle {
            width: Math.round(8 * root.ui)
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            color: root.greenColor
        }
        Text {
            text: (sddm.hostName ? String(sddm.hostName).toUpperCase() : "ARCH") + "  //  LOGIN"
            font.family: root.font
            font.pixelSize: Math.max(11, Math.round(13 * root.ui))
            font.letterSpacing: 2
            color: root.mutedColor
        }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: Math.round(root.width * 0.055)
        y: Math.round(32 * root.ui)
        text: String(config.themeName || "quickshell").toUpperCase() + "  ·  SDDM"
        font.family: root.font
        font.pixelSize: Math.max(11, Math.round(13 * root.ui))
        font.letterSpacing: 2
        color: root.accentAltColor
    }

    Column {
        x: Math.round(root.width * 0.06)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(4 * root.ui)

        Text {
            text: Qt.formatTime(root.now, "HH:mm")
            font.family: root.font
            font.pixelSize: Math.round(132 * root.ui)
            font.bold: true
            color: root.textColor
        }
        Text {
            text: Qt.formatDate(root.now, "dddd, dd MMMM yyyy")
            font.family: root.font
            font.pixelSize: Math.round(22 * root.ui)
            font.letterSpacing: 1.5
            color: root.textColor
            opacity: 0.84
        }
    }

    Rectangle {
        id: card
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: Math.round(root.width * 0.085)
        width: Math.min(Math.round(430 * root.ui), root.width - 64)
        height: form.implicitHeight + Math.round(48 * root.ui)
        radius: Math.round(18 * root.ui)
        color: Qt.rgba(root.surfaceColor.r, root.surfaceColor.g, root.surfaceColor.b, 0.80)
        border.width: 1
        border.color: root.lineColor

        Column {
            id: form
            x: Math.round(26 * root.ui)
            y: Math.round(24 * root.ui)
            width: parent.width - Math.round(52 * root.ui)
            spacing: Math.round(10 * root.ui)

            Row {
                spacing: Math.round(10 * root.ui)
                Text {
                    text: "󰌾"
                    font.family: root.iconFont
                    font.pixelSize: Math.round(22 * root.ui)
                    color: root.accentAltColor
                }
                Text {
                    text: "SIGN IN"
                    font.family: root.font
                    font.pixelSize: Math.round(13 * root.ui)
                    font.letterSpacing: 2
                    font.bold: true
                    color: root.textColor
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Text {
                text: "USERNAME"
                font.family: root.font
                font.pixelSize: Math.max(10, Math.round(11 * root.ui))
                font.letterSpacing: 1.4
                color: root.mutedColor
            }

            Rectangle {
                width: parent.width
                height: Math.round(42 * root.ui)
                radius: Math.round(10 * root.ui)
                color: root.baseColor
                border.width: 1
                border.color: userField.activeFocus ? root.accentColor : root.lineColor

                TextInput {
                    id: userField
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(14 * root.ui)
                    anchors.rightMargin: Math.round(14 * root.ui)
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: root.font
                    font.pixelSize: Math.round(15 * root.ui)
                    color: root.textColor
                    selectionColor: root.accentColor
                    selectedTextColor: root.baseColor
                    selectByMouse: true
                    clip: true
                    KeyNavigation.tab: passwordField
                    KeyNavigation.backtab: passwordField
                    onAccepted: passwordField.forceActiveFocus()
                    onTextChanged: if (root.messageIsError) {
                        root.message = ""
                        root.messageIsError = false
                    }
                }
            }

            Text {
                text: "PASSWORD"
                font.family: root.font
                font.pixelSize: Math.max(10, Math.round(11 * root.ui))
                font.letterSpacing: 1.4
                color: root.mutedColor
            }

            Rectangle {
                width: parent.width
                height: Math.round(42 * root.ui)
                radius: Math.round(10 * root.ui)
                color: root.baseColor
                border.width: 1
                border.color: passwordField.activeFocus ? root.accentColor : root.lineColor

                TextInput {
                    id: passwordField
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(14 * root.ui)
                    anchors.rightMargin: Math.round(14 * root.ui)
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    font.family: root.font
                    font.pixelSize: Math.round(15 * root.ui)
                    color: root.textColor
                    selectionColor: root.accentColor
                    selectedTextColor: root.baseColor
                    selectByMouse: true
                    clip: true
                    enabled: !root.busy
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                        | Qt.ImhHiddenText | Qt.ImhNoAutoUppercase
                    KeyNavigation.tab: userField
                    KeyNavigation.backtab: userField
                    onAccepted: root.tryLogin()
                    onTextChanged: if (root.messageIsError) {
                        root.message = ""
                        root.messageIsError = false
                    }
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(14 * root.ui)
                    anchors.verticalCenter: parent.verticalCenter
                    visible: passwordField.text.length === 0
                    enabled: false
                    text: "Password"
                    font.family: root.font
                    font.pixelSize: Math.round(15 * root.ui)
                    color: root.mutedColor
                    opacity: 0.6
                }
            }

            Text {
                text: "SESSION"
                font.family: root.font
                font.pixelSize: Math.max(10, Math.round(11 * root.ui))
                font.letterSpacing: 1.4
                color: root.mutedColor
            }

            Flow {
                width: parent.width
                spacing: Math.round(8 * root.ui)

                Repeater {
                    model: sessionModel
                    delegate: Rectangle {
                        id: sessionChip
                        readonly property bool active: root.sessionIndex === index
                        width: sessionText.implicitWidth + Math.round(24 * root.ui)
                        height: Math.round(32 * root.ui)
                        radius: Math.round(9 * root.ui)
                        color: active ? root.accentColor
                            : sessionMouse.containsMouse ? root.hoverColor : root.baseColor
                        border.width: 1
                        border.color: active ? root.accentColor : root.lineColor

                        Text {
                            id: sessionText
                            anchors.centerIn: parent
                            text: model.name
                            font.family: root.font
                            font.pixelSize: Math.round(13 * root.ui)
                            color: sessionChip.active ? root.baseColor : root.textColor
                        }
                        MouseArea {
                            id: sessionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.sessionIndex = index
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: root.message !== "" ? root.message
                    : (root.busy ? "Authenticating…" : "Press Enter to sign in")
                font.family: root.font
                font.pixelSize: Math.round(12 * root.ui)
                color: root.messageIsError ? root.errorColor : root.mutedColor
                elide: Text.ElideRight
            }

            Rectangle {
                width: parent.width
                height: Math.round(44 * root.ui)
                radius: Math.round(11 * root.ui)
                color: loginMouse.containsMouse && !root.busy ? root.accentAltColor : root.accentColor
                opacity: root.busy ? 0.65 : 1

                Text {
                    anchors.centerIn: parent
                    text: root.busy ? "Signing in…" : "Sign in"
                    font.family: root.font
                    font.pixelSize: Math.round(15 * root.ui)
                    font.bold: true
                    color: root.baseColor
                }
                MouseArea {
                    id: loginMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !root.busy
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.tryLogin()
                }
            }
        }
    }

    Row {
        anchors.top: card.bottom
        anchors.topMargin: Math.round(12 * root.ui)
        anchors.right: card.right
        spacing: Math.round(8 * root.ui)

        Rectangle {
            visible: sddm.canSuspend
            width: Math.round(42 * root.ui)
            height: width
            radius: Math.round(10 * root.ui)
            color: suspendMouse.containsMouse ? root.hoverColor
                : Qt.rgba(root.surfaceColor.r, root.surfaceColor.g, root.surfaceColor.b, 0.80)
            border.width: 1
            border.color: root.lineColor
            Text {
                anchors.centerIn: parent
                text: "󰒲"
                font.family: root.iconFont
                font.pixelSize: Math.round(18 * root.ui)
                color: root.mutedColor
            }
            MouseArea {
                id: suspendMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: sddm.suspend()
            }
        }

        Rectangle {
            visible: sddm.canReboot
            width: Math.round(42 * root.ui)
            height: width
            radius: Math.round(10 * root.ui)
            color: rebootMouse.containsMouse ? root.hoverColor
                : Qt.rgba(root.surfaceColor.r, root.surfaceColor.g, root.surfaceColor.b, 0.80)
            border.width: 1
            border.color: root.lineColor
            Text {
                anchors.centerIn: parent
                text: "󰜉"
                font.family: root.iconFont
                font.pixelSize: Math.round(18 * root.ui)
                color: root.mutedColor
            }
            MouseArea {
                id: rebootMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: sddm.reboot()
            }
        }

        Rectangle {
            visible: sddm.canPowerOff
            width: Math.round(42 * root.ui)
            height: width
            radius: Math.round(10 * root.ui)
            color: powerMouse.containsMouse ? Qt.rgba(root.errorColor.r, root.errorColor.g, root.errorColor.b, 0.25)
                : Qt.rgba(root.surfaceColor.r, root.surfaceColor.g, root.surfaceColor.b, 0.80)
            border.width: 1
            border.color: powerMouse.containsMouse ? root.errorColor : root.lineColor
            Text {
                anchors.centerIn: parent
                text: "󰐥"
                font.family: root.iconFont
                font.pixelSize: Math.round(18 * root.ui)
                color: powerMouse.containsMouse ? root.errorColor : root.mutedColor
            }
            MouseArea {
                id: powerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: sddm.powerOff()
            }
        }
    }

    Text {
        x: Math.round(root.width * 0.055)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(28 * root.ui)
        text: "⏎  submit   ·   Tab  next field"
        font.family: root.font
        font.pixelSize: Math.max(10, Math.round(12 * root.ui))
        color: root.mutedColor
        opacity: 0.8
    }
}
