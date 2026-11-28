import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.core.config
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: 12
    property bool compact: false
    property bool ownDiscovery: false
    readonly property var adapter: Bluetooth.defaultAdapter
    function stopDiscovery() {
        if (ownDiscovery && adapter?.discovering)
            adapter.discovering = false;
        ownDiscovery = false;
    }
    onVisibleChanged: if (!visible) stopDiscovery()
    Component.onDestruction: stopDiscovery()
    SettingText { text: root.adapter?.name || Language.text("Bluetooth-адаптер недоступен") }
    RowLayout {
        visible: !!root.adapter
        SettingButton {
            visible: !root.compact
            text: root.adapter?.enabled ? Language.text("Выключить") : Language.text("Включить")
            onClicked: root.adapter.enabled = !root.adapter.enabled
        }
        SettingButton {
            enabled: !!root.adapter?.enabled
            text: root.adapter?.discovering ? Language.text("Остановить поиск") : Language.text("Найти устройства")
            onClicked: {
                root.ownDiscovery = !root.adapter.discovering;
                root.adapter.discovering = root.ownDiscovery;
            }
        }
    }
    Repeater {
        model: root.compact && !root.adapter?.enabled ? [] : root.adapter?.devices?.values ?? []
        RowLayout {
            id: row
            Layout.fillWidth: true
            required property var modelData
            SettingText { text: row.modelData.name }
            SettingButton {
                text: row.modelData.connected ? Language.text("Отключить")
                    : row.modelData.paired ? Language.text("Подключить") : Language.text("Сопряжение")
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
