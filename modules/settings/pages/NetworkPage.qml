import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import Quickshell.Networking
import qs.core.config
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: 10
    property bool compact: false
    property var state: null
    property string error: ""
    property string selected: ""
    signal passwordRequested(var accessPoint)

    function call(action, identifier = "", secret = "") {
        if (job.running)
            return;
        error = "";
        job.execute(action, identifier, secret);
    }
    Component.onCompleted: call("status")

    NetworkJob {
        id: job
        onSucceeded: state => {
            root.state = state;
            if (job.connecting)
                root.selected = "";
        }
        onFailed: message => root.error = message
    }

    Connections {
        target: Networking
        function onWifiEnabledChanged() {
            root.selected = "";
            root.call("status");
        }
    }
    RowLayout {
        SettingButton { text: Language.text("Обновить"); enabled: !job.running; onClicked: root.call("status") }
        SettingButton { text: Language.text("Поиск Wi-Fi"); enabled: !job.running && Networking.wifiEnabled; onClicked: root.call("scan") }
    }
    SettingText {
        text: root.error || (job.running ? Language.text("Загрузка…")
            : root.state?.available === false ? Language.text("NetworkManager недоступен") : "")
        visible: !!text
    }
    Repeater {
        model: root.compact ? [] : root.state?.devices ?? []
        RowLayout {
            required property var modelData
            Layout.fillWidth: true
            SettingText { text: parent.modelData.id + " · " + parent.modelData.type + " · " + parent.modelData.state }
            SettingButton {
                text: Language.text("Отключить")
                visible: parent.modelData.state === "connected"
                enabled: !job.running
                onClicked: root.call("disconnect", parent.modelData.id)
            }
        }
    }
    SettingText {
        visible: root.compact ? !Networking.wifiEnabled : true
        text: root.compact ? Language.text("Wi-Fi выключен") : "Wi-Fi"
        color: Theme.textPrimary
    }
    Repeater {
        model: Networking.wifiEnabled ? (root.state?.wifi ?? []).filter(point => point.name) : []
        ColumnLayout {
            id: accessPoint
            required property var modelData
            Layout.fillWidth: true
            readonly property bool active: modelData.active === "*"
            readonly property bool secured: !!modelData.security && modelData.security !== "--"
                && modelData.security !== "OWE"
            function connectWithPassword() {
                if (!job.running && password.text) {
                    root.call("connect", modelData.id, password.text);
                    password.clear();
                }
            }
            RowLayout {
                Layout.fillWidth: true
                SettingText { text: accessPoint.modelData.name + " · " + accessPoint.modelData.strength + "%" }
                SettingButton {
                    text: Language.text(accessPoint.active ? "Подключено" : "Подключить")
                    selected: accessPoint.active || root.selected === accessPoint.modelData.id
                    enabled: !job.running && !accessPoint.active
                    onClicked: {
                        if (accessPoint.secured && root.compact) {
                            root.passwordRequested(accessPoint.modelData);
                        } else if (accessPoint.secured) {
                            root.selected = accessPoint.modelData.id;
                            Qt.callLater(() => password.forceActiveFocus());
                        } else {
                            root.call("connect", accessPoint.modelData.id);
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                visible: !accessPoint.active && root.selected === accessPoint.modelData.id && accessPoint.secured
                onVisibleChanged: if (!visible) password.clear()
                VisageTextField {
                    id: password
                    Layout.fillWidth: true
                    placeholderText: Language.text("Пароль Wi-Fi")
                    echoMode: TextInput.Password
                    onAccepted: accessPoint.connectWithPassword()
                }
                SettingButton {
                    text: Language.text("Подключить")
                    enabled: !job.running && !!password.text
                    onClicked: accessPoint.connectWithPassword()
                }
            }
        }
    }
    readonly property var shownProfiles: (root.state?.profiles ?? []).filter(profile =>
        !root.compact || (Networking.wifiEnabled && ["wifi", "802-11-wireless"].includes(profile.type)))
    SettingText {
        visible: root.shownProfiles.length > 0
        text: Language.text("Сохранённые подключения")
        color: Theme.textPrimary
    }
    Repeater {
        model: root.shownProfiles
        RowLayout {
            id: profile
            required property var modelData
            Layout.fillWidth: true
            SettingText { text: profile.modelData.name }
            SettingButton {
                text: Language.text("Подключить")
                enabled: !job.running
                onClicked: root.call("activate", profile.modelData.id)
            }
            SettingButton {
                text: Language.text("Удалить")
                visible: !root.compact
                enabled: !job.running
                onClicked: confirmation.open()
                Menu {
                    id: confirmation
                    MenuItem {
                        text: Language.text("Подтвердить удаление")
                        onTriggered: root.call("remove", profile.modelData.id)
                    }
                }
            }
        }
    }
}
