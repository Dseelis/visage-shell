import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.services
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: 16

    property string scheduleError: ""

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: brightnessControls.implicitHeight + 32
        radius: Theme.radius.lg
        color: Theme.surfaceVariant

        ColumnLayout {
            id: brightnessControls
            anchors.fill: parent
            anchors.margins: 16

            Text {
                Layout.fillWidth: true
                text: Language.text("Яркость встроенного экрана") + (ScreenBrightness.percent >= 0
                    ? " · " + Math.round(brightnessSlider.value) + "%" : "")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 15
            }

            Slider {
                id: brightnessSlider
                Layout.fillWidth: true
                from: 1
                to: 100
                stepSize: 1
                enabled: ScreenBrightness.percent >= 0
                Accessible.name: Language.text("Яркость встроенного экрана")
                palette.highlight: Theme.accent
                value: Math.max(1, ScreenBrightness.percent)
                onMoved: ScreenBrightness.setPercent(value)
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: ScreenBrightness.error || (ScreenBrightness.percent < 0 && !ScreenBrightness.busy
                    ? Language.text("Подсветка встроенного экрана недоступна.") : "")
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                wrapMode: Text.Wrap
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: nightControls.implicitHeight + 32
        radius: Theme.radius.lg
        color: Theme.surfaceVariant

        ColumnLayout {
            id: nightControls
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8

            Text {
                text: Language.text("Ночной свет")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 15
            }

            RowLayout {
                Layout.fillWidth: true
                Repeater {
                    model: [
                        { key: "off", label: Language.text("Выключен") },
                        { key: "always", label: Language.text("Всегда") },
                        { key: "schedule", label: Language.text("По расписанию") }
                    ]
                    SettingButton {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.label
                        selected: DeviceSettings.nightMode === modelData.key
                        onClicked: Config.appearance.set("display.nightMode", modelData.key)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: DeviceSettings.nightMode === "schedule"

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        text: Language.text("Начало (ЧЧ:ММ)")
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    VisageTextField {
                        id: startTime
                        Layout.fillWidth: true
                        text: DeviceSettings.nightStart
                        Accessible.name: Language.text("Начало (ЧЧ:ММ)")
                        color: Theme.textPrimary
                        palette.base: Theme.surface
                        maximumLength: 5
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        text: Language.text("Конец (ЧЧ:ММ)")
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    VisageTextField {
                        id: endTime
                        Layout.fillWidth: true
                        text: DeviceSettings.nightEnd
                        Accessible.name: Language.text("Конец (ЧЧ:ММ)")
                        color: Theme.textPrimary
                        palette.base: Theme.surface
                        maximumLength: 5
                    }
                }

                SettingButton {
                    text: Language.text("Сохранить время")
                    Layout.alignment: Qt.AlignBottom
                    onClicked: {
                        if (!DeviceSettings.validTime(startTime.text) || !DeviceSettings.validTime(endTime.text)
                                || startTime.text === endTime.text) {
                            root.scheduleError = Language.text("Введите два разных времени в формате ЧЧ:ММ.");
                            return;
                        }
                        root.scheduleError = "";
                        Config.appearance.set("display.nightStart", startTime.text);
                        Config.appearance.set("display.nightEnd", endTime.text);
                    }
                }
            }

            Text {
                text: Language.text("Цветовая температура") + " · " + Math.round(temperature.value) + " K"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
            }

            Slider {
                id: temperature
                Layout.fillWidth: true
                from: 2000
                to: 5500
                stepSize: 100
                value: DeviceSettings.temperature
                palette.highlight: Theme.accent
                Accessible.name: Language.text("Цветовая температура")
                onMoved: temperatureDebounce.restart()
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Repeater {
                    model: [
                        { label: "2700 K", value: 2700 },
                        { label: "3400 K", value: 3400 },
                        { label: "4200 K", value: 4200 },
                        { label: "5000 K", value: 5000 }
                    ]
                    SettingButton {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.label
                        selected: Math.round(temperature.value) === modelData.value
                        onClicked: {
                            temperature.value = modelData.value;
                            Config.appearance.set("display.temperature", modelData.value);
                        }
                    }
                }
            }

            Timer {
                id: temperatureDebounce
                interval: 350
                onTriggered: Config.appearance.set("display.temperature", Math.round(temperature.value))
            }

            Text {
                Layout.fillWidth: true
                visible: DeviceSettings.nightMode !== "off"
                text: root.scheduleError || Language.text(DeviceSettings.nightError)
                    || (DeviceSettings.nightActive ? Language.text("Ночной свет активен")
                        : DeviceSettings.nightRequested ? Language.text("Загрузка…") : Language.text("Ожидание расписания"))
                color: DeviceSettings.nightError || root.scheduleError ? Theme.error : Theme.textSecondary
                wrapMode: Text.Wrap
            }
        }
    }
}
