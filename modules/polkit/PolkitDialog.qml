import QtQuick
import qs.core.config
import QtQuick.Layouts
import Quickshell.Services.Polkit
import qs.components
import qs.core.theme

Item {
    id: root

    readonly property bool active: agent.isActive && root.flow !== null

    PolkitAgent {
        id: agent

        onAuthenticationRequestStarted: {
            passwordInput.text = "";
            focusTimer.restart();
        }
    }

    readonly property var flow: agent.flow

    Timer {
        id: focusTimer
        interval: 40
        onTriggered: passwordInput.forceActiveFocus()
    }

    Connections {
        target: root.flow
        function onIsResponseRequiredChanged() {
            if (root.flow && root.flow.isResponseRequired)
                focusTimer.restart();
        }
    }

    function submit() {
        if (!flow)
            return;
        flow.submit(passwordInput.text);
        passwordInput.text = "";
    }

    function cancel() {
        if (!flow)
            return;
        passwordInput.text = "";
        flow.cancelAuthenticationRequest();
    }

    OverlayWindow {
        open: agent.isActive && root.flow !== null
        dismissOnOutsideClick: false
        onCloseRequested: root.cancel()

        onOpenChanged: {
            if (open) {
                passwordInput.text = "";
                passwordInput.forceActiveFocus();
            }
        }

        Rectangle {
            width: 420
            implicitHeight: layout.implicitHeight + Theme.spacing.xl * 2
            radius: Theme.radius.lg
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: Theme.border

            ColumnLayout {
                id: layout
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: Theme.spacing.xl
                }
                spacing: Theme.spacing.md

                Text {
                    Layout.fillWidth: true
                    text: Language.text("Требуется авторизация")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.lg
                    font.weight: Theme.fontWeight.bold
                }

                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: root.flow ? root.flow.message : ""
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                }

                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.flow ? root.flow.actionId : ""
                    color: Theme.textTertiary
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSize.xs
                    elide: Text.ElideMiddle
                }

                // Сообщение об ошибке / подсказка от PAM
                Rectangle {
                    Layout.fillWidth: true
                    visible: root.flow && root.flow.supplementaryMessage.length > 0
                    implicitHeight: suppText.implicitHeight + Theme.spacing.sm * 2
                    radius: Theme.radius.sm
                    color: root.flow && root.flow.supplementaryIsError
                         ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.14)
                         : Theme.surfaceVariant
                    border.width: Theme.borderWidth
                    border.color: root.flow && root.flow.supplementaryIsError ? Theme.error : Theme.borderSubtle

                    Text {
                        id: suppText
                        anchors {
                            fill: parent
                            margins: Theme.spacing.sm
                        }
                        wrapMode: Text.WordWrap
                        text: root.flow ? root.flow.supplementaryMessage : ""
                        color: root.flow && root.flow.supplementaryIsError ? Theme.error : Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                    }
                }

                // Поле ввода пароля
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.xs
                    visible: root.flow && root.flow.isResponseRequired

                    Text {
                        text: root.flow && root.flow.inputPrompt.length > 0 ? root.flow.inputPrompt : Language.text("Пароль:")
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: Theme.radius.sm
                        color: Theme.surfaceVariant
                        border.width: Theme.borderWidth
                        border.color: passwordInput.activeFocus ? Theme.borderFocus : Theme.borderSubtle

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.IBeamCursor
                            onClicked: passwordInput.forceActiveFocus()
                        }

                        TextInput {
                            id: passwordInput
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.md
                            anchors.rightMargin: Theme.spacing.md
                            verticalAlignment: TextInput.AlignVCenter
                            focus: true
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.md
                            echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
                            clip: true

                            Keys.onReturnPressed: root.submit()
                            Keys.onEnterPressed: root.submit()
                        }
                    }
                }

                // Кнопки
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: 96
                        implicitHeight: 34
                        radius: Theme.radius.sm
                        color: cancelMouse.containsMouse ? Theme.interactiveHover : Theme.surfaceVariant
                        border.width: Theme.borderWidth
                        border.color: Theme.borderSubtle

                        Text {
                            anchors.centerIn: parent
                            text: Language.text("Отмена")
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.md
                        }
                        MouseArea {
                            id: cancelMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.cancel()
                        }
                    }

                    Rectangle {
                        implicitWidth: 120
                        implicitHeight: 34
                        radius: Theme.radius.sm
                        color: okMouse.containsMouse ? Theme.accentHover : Theme.accent

                        Text {
                            anchors.centerIn: parent
                            text: Language.text("Подтвердить")
                            color: Theme.onAccent
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.md
                            font.weight: Theme.fontWeight.medium
                        }
                        MouseArea {
                            id: okMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.submit()
                        }
                    }
                }
            }
        }
    }
}
