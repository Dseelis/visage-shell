import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core.config
import qs.core.theme

OverlayWindow {
    id: root

    required property var accessPoint
    property string error: ""

    dismissOnOutsideClick: !job.running
    dismissOnEscape: !job.running
    onOpenChanged: if (open) Qt.callLater(() => password.forceActiveFocus())

    function connectWifi() {
        if (root.accessPoint?.id && password.text && !job.running) {
            error = "";
            job.execute("connect", root.accessPoint.id, password.text);
            password.clear();
        }
    }

    NetworkJob {
        id: job
        onSucceeded: root.closeRequested()
        onFailed: message => {
            root.error = message;
            Qt.callLater(() => password.forceActiveFocus());
        }
    }

    Rectangle {
        width: Math.max(1, Math.min(390, root.width - 32))
        height: content.implicitHeight + 32
        color: Theme.surface
        radius: Theme.radius.xl
        border.color: Theme.border
        border.width: Theme.borderWidth

        ColumnLayout {
            id: content
            anchors.fill: parent
            anchors.margins: 16
            spacing: Theme.spacing.md

            SettingText {
                text: root.accessPoint?.name || "Wi-Fi"
                color: Theme.textPrimary
                font.pixelSize: Theme.fontSize.xl
                font.weight: Font.DemiBold
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
            }

            VisageTextField {
                id: password
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                enabled: !job.running
                focus: true
                placeholderText: Language.text("Пароль Wi-Fi")
                Accessible.name: placeholderText
                echoMode: TextInput.Password
                inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                onAccepted: root.connectWifi()
            }

            SettingText {
                text: root.error
                visible: !!text
                color: Theme.error
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                SettingButton {
                    text: Language.text("Отмена")
                    enabled: !job.running
                    onClicked: root.closeRequested()
                }
                SettingButton {
                    text: Language.text(job.running ? "Подключение…" : "Подключить")
                    enabled: !job.running && !!password.text
                    filled: true
                    onClicked: root.connectWifi()
                }
            }
        }
    }
}
