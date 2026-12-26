import QtQuick 2.0
import QtQuick.Window 2.0
import SddmComponents 2.0

Rectangle {
    id: container
    width: Screen.width
    height: Screen.height
    color: "#161616"

    LayoutMirroring.enabled: Qt.locale().textDirection == Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    property int sessionIndex: session.index

    TextConstants { id: textConstants }

    Connections {
        target: sddm

        function onLoginSucceeded() {
            errorMessage.color = "#08bdba"
            errorMessage.text = textConstants.loginSucceeded
        }

        function onLoginFailed() {
            password.text = ""
            errorMessage.color = "#ee5396"
            errorMessage.text = textConstants.loginFailed
        }

        function onInformationMessage(message) {
            errorMessage.color = "#ee5396"
            errorMessage.text = message
        }
    }

    // Background Image or Matugen true-black
    Background {
        anchors.fill: parent
        source: Qt.resolvedUrl(config.background)
        fillMode: Image.PreserveAspectCrop
        opacity: 0.40
    }

    // Centered clock and date above the login card
    Column {
        id: clockBlock
        anchors.top: parent.top
        anchors.topMargin: 52
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 2

        Clock {
            id: clock
            color: "#f2f4f8"
            timeFont.family: "JetBrains Mono NF"
            timeFont.pointSize: 58
            timeFont.bold: true
            dateFont.family: "JetBrains Mono NF"
            dateFont.pointSize: 14
        }
    }

    // Center Card: Matugen Themed Login Plate
    Rectangle {
        id: loginCard
        anchors.centerIn: parent
        width: 380
        height: 480
        radius: 16
        color: Qt.rgba(0.09, 0.09, 0.11, 0.94) // Oxocarbon true-black
        border.width: 1
        border.color: Qt.rgba(0.745, 0.584, 1.0, 0.25) // 1px violet #be95ff @ 25%

        Column {
            id: mainColumn
            anchors.centerIn: parent
            width: parent.width - 48
            spacing: 16

            // Host / Welcome Header
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Welcome back"
                    font.pixelSize: 22
                    font.bold: true
                    color: "#f2f4f8"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: sddm.hostName || "Hyprland Session"
                    font.pixelSize: 12
                    color: "#08bdba"
                }
            }

            // Username Field (last login preselected)
            Column {
                width: parent.width
                spacing: 4

                Text {
                    text: textConstants.userName
                    font.bold: true
                    font.pixelSize: 11
                    color: "#8d8d8d"
                }

                TextBox {
                    id: name
                    width: parent.width
                    height: 36
                    radius: 8
                    color: Qt.rgba(0.15, 0.15, 0.18, 0.80)
                    borderColor: Qt.rgba(0.745, 0.584, 1.0, 0.30)
                    textColor: "#f2f4f8"
                    font.pixelSize: 13
                    text: userModel.lastUser.length > 0 ? userModel.lastUser : ""

                    KeyNavigation.backtab: rebootButton
                    KeyNavigation.tab: password

                    Keys.onPressed: {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            sddm.login(name.text, password.text, sessionIndex)
                            event.accepted = true
                        }
                    }
                }
            }

            // Password Field
            Column {
                width: parent.width
                spacing: 4

                Text {
                    text: textConstants.password
                    font.bold: true
                    font.pixelSize: 11
                    color: "#8d8d8d"
                }

                PasswordBox {
                    id: password
                    width: parent.width
                    height: 36
                    radius: 8
                    color: Qt.rgba(0.15, 0.15, 0.18, 0.80)
                    borderColor: "#08bdba"
                    textColor: "#f2f4f8"
                    font.pixelSize: 14

                    KeyNavigation.backtab: name
                    KeyNavigation.tab: session

                    Keys.onPressed: {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            sddm.login(name.text, password.text, sessionIndex)
                            event.accepted = true
                        }
                    }
                }
            }

            // Session & Layout Selectors
            Row {
                width: parent.width
                spacing: 12

                Column {
                    width: (parent.width - 12) * 0.65
                    spacing: 4

                    Text {
                        text: textConstants.session
                        font.bold: true
                        font.pixelSize: 11
                        color: "#8d8d8d"
                    }

                    ComboBox {
                        id: session
                        width: parent.width
                        height: 32
                        font.pixelSize: 12
                        color: Qt.rgba(0.15, 0.15, 0.18, 0.80)
                        borderColor: Qt.rgba(0.745, 0.584, 1.0, 0.30)
                        textColor: "#f2f4f8"
                        arrowIcon: Qt.resolvedUrl("angle-down.png")

                        model: sessionModel
                        index: sessionModel.lastIndex

                        KeyNavigation.backtab: password
                        KeyNavigation.tab: layoutBox
                    }
                }

                Column {
                    width: (parent.width - 12) * 0.35
                    spacing: 4

                    Text {
                        text: textConstants.layout
                        font.bold: true
                        font.pixelSize: 11
                        color: "#8d8d8d"
                    }

                    LayoutBox {
                        id: layoutBox
                        width: parent.width
                        height: 32
                        font.pixelSize: 12
                        color: Qt.rgba(0.15, 0.15, 0.18, 0.80)
                        borderColor: Qt.rgba(0.745, 0.584, 1.0, 0.30)
                        textColor: "#f2f4f8"
                        arrowIcon: Qt.resolvedUrl("angle-down.png")

                        KeyNavigation.backtab: session
                        KeyNavigation.tab: loginButton
                    }
                }
            }

            // Status / Error message
            Text {
                id: errorMessage
                anchors.horizontalCenter: parent.horizontalCenter
                text: textConstants.prompt
                font.pixelSize: 11
                color: "#ee5396"
            }

            // Buttons: Login, Shutdown, Reboot (order kept)
            Row {
                spacing: 8
                anchors.horizontalCenter: parent.horizontalCenter

                Button {
                    id: loginButton
                    text: textConstants.login
                    height: 34
                    width: 100
                    color: "#08bdba"
                    textColor: "#161616"
                    activeColor: "#be95ff"

                    onClicked: sddm.login(name.text, password.text, sessionIndex)

                    KeyNavigation.backtab: layoutBox
                    KeyNavigation.tab: shutdownButton
                }

                Button {
                    id: shutdownButton
                    text: textConstants.shutdown
                    height: 34
                    width: 100
                    color: Qt.rgba(0.93, 0.33, 0.59, 0.20)
                    borderColor: Qt.rgba(0.93, 0.33, 0.59, 0.40)
                    textColor: "#ee5396"

                    onClicked: sddm.powerOff()

                    KeyNavigation.backtab: loginButton
                    KeyNavigation.tab: rebootButton
                }

                Button {
                    id: rebootButton
                    text: textConstants.reboot
                    height: 34
                    width: 100
                    color: Qt.rgba(0.18, 0.18, 0.22, 0.70)
                    borderColor: Qt.rgba(0.745, 0.584, 1.0, 0.25)
                    textColor: "#8d8d8d"

                    onClicked: sddm.reboot()

                    KeyNavigation.backtab: shutdownButton
                    KeyNavigation.tab: name
                }
            }
        }
    }

    Component.onCompleted: {
        if (name.text == "") {
            name.text = ""
        }
        password.focus = true
    }
}
