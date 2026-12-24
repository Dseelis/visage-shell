import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.core.config
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property bool compact: false
    property bool ownDiscovery: false
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: root.compact && !root.adapter?.enabled ? [] : (root.adapter?.devices?.values ?? [])

    function startDiscovery() {
        if (visible && adapter && adapter.enabled && !adapter.discovering) {
            ownDiscovery = true;
            adapter.discovering = true;
        }
    }

    function stopDiscovery() {
        if (ownDiscovery && adapter?.discovering)
            adapter.discovering = false;
        ownDiscovery = false;
    }

    Component.onCompleted: startDiscovery()
    onVisibleChanged: {
        if (visible)
            startDiscovery();
        else
            stopDiscovery();
    }
    onAdapterChanged: startDiscovery()
    Component.onDestruction: stopDiscovery()

    Connections {
        target: root.adapter
        function onEnabledChanged() {
            if (root.visible && root.adapter?.enabled)
                root.startDiscovery();
            else if (!root.adapter?.enabled)
                root.ownDiscovery = false;
        }
    }

    // Adapter header card
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: adapterRow.implicitHeight + Theme.spacing.md * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        RowLayout {
            id: adapterRow
            anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: Theme.spacing.md }
            spacing: Theme.spacing.sm

            Rectangle {
                Layout.preferredWidth: 8
                Layout.preferredHeight: 8
                radius: 4
                color: root.adapter?.enabled ? Theme.success : Theme.textTertiary
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: root.adapter?.name || Language.text("Bluetooth-адаптер недоступен")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    visible: !!root.adapter
                    text: root.adapter?.discovering ? Language.text("Поиск…")
                        : root.adapter?.enabled ? Language.text("Включён") : Language.text("Выключен")
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.xs
                }
            }

            SettingButton {
                visible: !!root.adapter
                enabled: !!root.adapter?.enabled
                text: root.adapter?.discovering ? Language.text("Остановить поиск") : Language.text("Найти устройства")
                onClicked: {
                    root.ownDiscovery = !root.adapter.discovering;
                    root.adapter.discovering = root.ownDiscovery;
                }
            }

            VisageSwitch {
                visible: !root.compact && !!root.adapter
                checked: !!root.adapter?.enabled
                Accessible.name: root.adapter?.name || "Bluetooth"
                onToggled: root.adapter.enabled = checked
            }
        }
    }

    // Devices card
    Rectangle {
        visible: !!root.adapter && (!root.compact || root.adapter.enabled)
        Layout.fillWidth: true
        implicitHeight: devicesCol.implicitHeight + Theme.spacing.md * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: devicesCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.md }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Устройства") + (root.devices.length > 0 ? " · " + root.devices.length : "")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            SettingText {
                visible: root.devices.length === 0
                text: root.adapter?.discovering ? Language.text("Поиск…") : Language.text("Ничего не найдено")
            }

            Repeater {
                model: root.devices

                Rectangle {
                    id: row
                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: devRow.implicitHeight + 16
                    radius: Theme.radius.md
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: row.modelData.connected ? Theme.accent : Theme.borderSubtle

                    RowLayout {
                        id: devRow
                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: 10 }
                        spacing: Theme.spacing.sm

                        Rectangle {
                            Layout.preferredWidth: 8
                            Layout.preferredHeight: 8
                            radius: 4
                            color: row.modelData.connected ? Theme.success
                                : row.modelData.paired ? Theme.accent : Theme.textTertiary
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: row.modelData.name
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.sm
                                font.weight: row.modelData.connected ? Font.DemiBold : Font.Medium
                                elide: Text.ElideRight
                            }

                            Text {
                                text: row.modelData.connected ? Language.text("Подключено")
                                    : row.modelData.paired ? Language.text("Сопряжено")
                                    : Language.text("Не сопряжено")
                                color: row.modelData.connected ? Theme.accent : Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.xs
                            }
                        }

                        SettingButton {
                            text: row.modelData.connected ? Language.text("Отключить")
                                : row.modelData.paired ? Language.text("Подключить") : Language.text("Сопряжение")
                            filled: !row.modelData.connected && row.modelData.paired
                            onClicked: {
                                if (row.modelData.connected) row.modelData.disconnect();
                                else if (row.modelData.paired) row.modelData.connect();
                                else row.modelData.pair();
                            }
                        }

                        SettingButton {
                            visible: !root.compact && row.modelData.paired
                            text: Language.text("Удалить")
                            onClicked: row.modelData.forget()
                        }
                    }
                }
            }
        }
    }
}
