import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import Quickshell.Networking
import qs.core.config
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property bool compact: false
    property var state: null
    property string error: ""
    property string selected: ""
    readonly property bool setupBusy: job.running
    signal passwordRequested(var accessPoint)

    readonly property var deviceTypes: ({
        ethernet: "Ethernet", wifi: "Wi-Fi", loopback: "Локальный интерфейс",
        bridge: "Сетевой мост", tunnel: "Туннель", tun: "Туннель", dummy: "Виртуальный интерфейс"
    })
    readonly property var deviceStates: ({
        connected: "Подключено", disconnected: "Отключено", unavailable: "Недоступно",
        unmanaged: "Без управления", connecting: "Подключение…", disconnecting: "Отключение…",
        failed: "Сбой подключения", "connected (externally)": "Подключено вне NetworkManager"
    })

    readonly property var wifiNetworks: {
        if (!Networking.wifiEnabled)
            return [];
        const list = (root.state?.wifi ?? []).filter(point => point.name);
        return list.slice().sort((a, b) => {
            const aa = a.active === "*" ? 1 : 0;
            const ba = b.active === "*" ? 1 : 0;
            if (aa !== ba)
                return ba - aa;
            return Number(b.strength || 0) - Number(a.strength || 0);
        });
    }

    readonly property var shownProfiles: (root.state?.profiles ?? []).filter(profile =>
        !root.compact || (Networking.wifiEnabled && ["wifi", "802-11-wireless"].includes(profile.type)))

    function call(action, identifier = "", secret = "") {
        if (job.running)
            return;
        error = "";
        job.execute(action, identifier, secret);
    }

    function autoScan() {
        if (!visible)
            return;
        call(Networking.wifiEnabled ? "scan" : "status");
    }

    Component.onCompleted: autoScan()
    onVisibleChanged: {
        if (visible)
            autoScan();
    }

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
            if (root.visible)
                root.autoScan();
        }
    }

    // Actions row
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        SettingButton {
            text: Language.text("Обновить")
            enabled: !job.running
            onClicked: root.call("status")
        }

        SettingButton {
            text: Language.text("Поиск Wi-Fi")
            filled: true
            enabled: !job.running && Networking.wifiEnabled
            onClicked: root.call("scan")
        }

        Item { Layout.fillWidth: true }

        SettingText {
            visible: !!text
            text: root.error || (job.running ? Language.text("Загрузка…")
                : root.state?.available === false ? Language.text("NetworkManager недоступен") : "")
            color: root.error || root.state?.available === false ? Theme.error : Theme.textSecondary
            Layout.fillWidth: false
        }
    }

    // Network devices card (hidden in compact popup)
    SettingsCard {
        visible: !root.compact && (root.state?.devices ?? []).length > 0
        Layout.fillWidth: true
        implicitHeight: devicesCol.implicitHeight + Theme.spacing.md * 2

        ColumnLayout {
            id: devicesCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.md }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Адаптеры")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            Repeater {
                model: root.state?.devices ?? []

                Rectangle {
                    id: devRow
                    required property var modelData
                    readonly property bool connected: modelData.state === "connected"

                    Layout.fillWidth: true
                    implicitHeight: devInner.implicitHeight + 14
                    radius: Theme.radius.md
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: devRow.connected ? Theme.accent : Theme.borderSubtle

                    RowLayout {
                        id: devInner
                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: 10 }
                        spacing: Theme.spacing.sm

                        Rectangle {
                            Layout.preferredWidth: 8
                            Layout.preferredHeight: 8
                            radius: 4
                            color: devRow.connected ? Theme.success : Theme.textTertiary
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: devRow.modelData.id
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.sm
                                font.weight: Font.Medium
                            }
                            Text {
                                text: Language.text(root.deviceTypes[devRow.modelData.type] ?? devRow.modelData.type)
                                    + " · " + Language.text(root.deviceStates[devRow.modelData.state] ?? devRow.modelData.state)
                                color: Theme.textSecondary
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize.xs
                            }
                        }

                        SettingButton {
                            text: Language.text("Отключить")
                            visible: devRow.connected
                            enabled: !job.running
                            onClicked: root.call("disconnect", devRow.modelData.id)
                        }
                    }
                }
            }
        }
    }

    // Wi-Fi networks card
    SettingsCard {
        visible: root.compact ? !Networking.wifiEnabled || root.wifiNetworks.length > 0 : true
        Layout.fillWidth: true
        implicitHeight: wifiCol.implicitHeight + Theme.spacing.md * 2

        ColumnLayout {
            id: wifiCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.md }
            spacing: Theme.spacing.sm

            Text {
                text: Networking.wifiEnabled ? "Wi-Fi" : Language.text("Wi-Fi выключен")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            SettingText {
                visible: Networking.wifiEnabled && root.wifiNetworks.length === 0
                text: job.running ? Language.text("Загрузка…") : Language.text("Ничего не найдено")
            }

            Repeater {
                model: root.wifiNetworks

                Rectangle {
                    id: accessPoint
                    required property var modelData
                    readonly property bool active: modelData.active === "*"
                    readonly property bool secured: !!modelData.security && modelData.security !== "--"
                        && modelData.security !== "OWE"

                    function connectWithPassword() {
                        if (!job.running && password.text) {
                            root.call("connect", modelData.id, password.text);
                            password.clear();
                        }
                    }

                    Layout.fillWidth: true
                    implicitHeight: apCol.implicitHeight + 16
                    radius: Theme.radius.md
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: accessPoint.active ? Theme.accent : Theme.borderSubtle

                    ColumnLayout {
                        id: apCol
                        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
                        spacing: Theme.spacing.sm

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spacing.sm

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    text: accessPoint.modelData.name
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize.sm
                                    font.weight: accessPoint.active ? Font.DemiBold : Font.Medium
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: (accessPoint.secured ? "🔒 " : "") + accessPoint.modelData.strength + "%"
                                        + (accessPoint.secured ? " · " + accessPoint.modelData.security : "")
                                    color: accessPoint.active ? Theme.accent : Theme.textSecondary
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontSize.xs
                                }
                            }

                            SettingButton {
                                text: Language.text(accessPoint.active ? "Подключено" : "Подключить")
                                selected: accessPoint.active || root.selected === accessPoint.modelData.id
                                enabled: !job.running && !accessPoint.active
                                onClicked: {
                                    if (accessPoint.secured && root.compact) {
                                        root.passwordRequested(accessPoint.modelData);
                                    } else if (accessPoint.secured) {
                                        root.selected = root.selected === accessPoint.modelData.id ? "" : accessPoint.modelData.id;
                                        if (root.selected)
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
                            spacing: Theme.spacing.sm

                            VisageTextField {
                                id: password
                                Layout.fillWidth: true
                                placeholderText: Language.text("Пароль Wi-Fi")
                                echoMode: TextInput.Password
                                onAccepted: accessPoint.connectWithPassword()
                            }

                            SettingButton {
                                text: Language.text("Подключить")
                                filled: true
                                enabled: !job.running && !!password.text
                                onClicked: accessPoint.connectWithPassword()
                            }
                        }
                    }
                }
            }
        }
    }

    // Saved profiles card
    SettingsCard {
        visible: root.shownProfiles.length > 0
        Layout.fillWidth: true
        implicitHeight: profilesCol.implicitHeight + Theme.spacing.md * 2

        ColumnLayout {
            id: profilesCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.md }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Сохранённые подключения")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            Repeater {
                model: root.shownProfiles

                Rectangle {
                    id: profile
                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: profRow.implicitHeight + 14
                    radius: Theme.radius.md
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: Theme.borderSubtle

                    RowLayout {
                        id: profRow
                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: 10 }
                        spacing: Theme.spacing.sm

                        Text {
                            Layout.fillWidth: true
                            text: profile.modelData.name
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.sm
                            elide: Text.ElideRight
                        }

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
        }
    }
}
