import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import QtQuick.Layouts

Rectangle {
    id: greeter

    width: Screen.width
    height: Screen.height
    color: "#17151a"

    Loader {
        id: scene
        source: "theme/Main.qml"
        anchors.fill: parent
        focus: true
        opacity: 0

        onLoaded: {
            if (item.clockLocale !== undefined)
                item.clockLocale = Qt.locale();
            if (item.clock24h !== undefined) {
                const preference = typeof config === "undefined" ? "" : config.clock24h;
                item.clock24h = preference === undefined || preference === null || String(preference) === ""
                    || String(preference).toLowerCase() === "true";
            }
            entrance.start();
            Qt.callLater(() => scene.forceActiveFocus(Qt.OtherFocusReason));
        }

        NumberAnimation {
            id: entrance
            target: scene
            property: "opacity"
            from: 0
            to: 1
            duration: 320
            easing.type: Easing.OutCubic
        }
    }

    Loader {
        anchors.centerIn: parent
        active: scene.status === Loader.Error
        focus: active
        sourceComponent: fallback
    }

    Component {
        id: fallback

        ColumnLayout {
            id: form
            width: 300
            spacing: 10

            function submit() {
                if (typeof sddm !== "undefined")
                    sddm.login(username.text, password.text, Math.max(0, session.currentIndex));
            }

            Component.onCompleted: password.forceActiveFocus()

            Label {
                text: qsTr("Sign in")
                color: "#f4edf5"
                font.pixelSize: 24
            }
            TextField {
                id: username
                Layout.fillWidth: true
                text: typeof userModel === "undefined" ? "" : userModel.lastUser
                placeholderText: qsTr("Username")
                onAccepted: password.forceActiveFocus()
            }
            TextField {
                id: password
                Layout.fillWidth: true
                echoMode: TextInput.Password
                placeholderText: qsTr("Password")
                onAccepted: form.submit()
            }
            ComboBox {
                id: session
                Layout.fillWidth: true
                model: typeof sessionModel === "undefined" ? null : sessionModel
                textRole: "name"
                currentIndex: typeof sessionModel === "undefined" ? -1 : Math.max(0, sessionModel.lastIndex)
            }
            Button {
                Layout.fillWidth: true
                text: qsTr("Sign in")
                onClicked: form.submit()
            }
            Label {
                id: failure
                visible: false
                text: qsTr("Login failed")
                color: "#f19c96"
            }
            Connections {
                target: typeof sddm === "undefined" ? null : sddm
                ignoreUnknownSignals: true
                function onLoginFailed() {
                    password.clear();
                    failure.visible = true;
                    password.forceActiveFocus();
                }
            }
        }
    }
}
