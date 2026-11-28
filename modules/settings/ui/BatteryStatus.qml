import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.core.config
import qs.core.theme

ColumnLayout {
    id: root
    readonly property var battery: UPower.displayDevice
    readonly property int seconds: UPower.onBattery ? battery?.timeToEmpty ?? 0 : battery?.timeToFull ?? 0
    SettingText {
        text: root.battery?.isLaptopBattery
            ? Language.text("Заряд аккумулятора") + " · " + Math.round(root.battery.percentage * 100) + "%"
            : Language.text("Аккумулятор не обнаружен")
        color: Theme.textPrimary
    }
    SettingText {
        visible: root.seconds > 0
        text: (UPower.onBattery ? Language.text("Осталось") : Language.text("До полной зарядки"))
            + " · " + Math.floor(root.seconds / 3600) + "h " + Math.floor(root.seconds % 3600 / 60) + "min"
    }
    SettingText {
        visible: !!root.battery?.isLaptopBattery && UPower.onBattery && root.battery.percentage <= 0.20
        color: Theme.warning
        text: Language.text("Низкий заряд аккумулятора")
    }
}
