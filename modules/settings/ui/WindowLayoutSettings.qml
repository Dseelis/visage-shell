import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils

ColumnLayout {
    id: root
    spacing: 8
    property var values: []
    property string message: ""

    Component.onCompleted: job.start(["desktop"])

    DesktopSettingsJob {
        id: job
        onSucceeded: result => {
            if (root.values.length)
                root.message = Language.text("Настройки сохранены");
            root.values = result.layout;
            center.currentIndex = ["never", "always", "on-overflow"].indexOf(result.layoutExtra[0]);
            widthPercent.value = result.layoutExtra[1];
            animation.value = result.layoutExtra[2];
            const extra = result.niri2612 || [0, 0];
            transparentBackdrop.checked = !!extra[0];
            fullscreenVrr.checked = !!extra[1];
        }
        onFailed: message => root.message = message
    }

    Text {
        text: Language.text("Оформление окон")
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: 16
    }

    Repeater {
        model: root.values.length ? [
            { label: Language.text("Отступ между окнами"), max: 48 },
            { label: Language.text("Толщина обводки"), max: 8 },
            { label: Language.text("Тени"), max: 1, toggle: true },
            { label: Language.text("Размытие тени"), max: 80 },
            { label: Language.text("Скругление углов"), max: 32 },
            { label: Language.text("Толщина рамки фокуса"), max: 8 },
            { label: Language.text("Постоянные рабочие столы"), min: 1, max: 12 }
        ] : []
        RowLayout {
            id: row
            required property var modelData
            required property int index
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: row.modelData.label
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                wrapMode: Text.Wrap
            }
            VisageSwitch {
                visible: !!row.modelData.toggle
                enabled: !job.running
                checked: !!root.values[row.index]
                Accessible.name: row.modelData.label
                onToggled: root.values[row.index] = checked ? 1 : 0
            }
            VisageSpinBox {
                visible: !row.modelData.toggle
                enabled: !job.running
                from: row.modelData.min ?? 0
                to: row.modelData.max
                value: root.values[row.index]
                editable: true
                Accessible.name: row.modelData.label
                palette.base: Theme.surface
                palette.text: Theme.textPrimary
                palette.buttonText: Theme.textPrimary
                onValueModified: root.values[row.index] = value
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        SettingText { text: Language.text("Центрирование колонок") }
        VisageComboBox {
            id: center
            model: ["Never", "Always", "On overflow"]
        }
    }
    RowLayout {
        Layout.fillWidth: true
        SettingText { text: Language.text("Ширина колонки, %") }
        VisageSpinBox { id: widthPercent; from: 10; to: 100; value: 50; editable: true }
    }
    RowLayout {
        Layout.fillWidth: true
        SettingText { text: Language.text("Анимации Niri, %") }
        VisageSpinBox { id: animation; from: 0; to: 200; stepSize: 10; value: 100; editable: true }
    }
    RowLayout {
        Layout.fillWidth: true
        SettingText { text: Language.text("Прозрачный фон в полном экране") }
        VisageSwitch { id: transparentBackdrop; enabled: !job.running }
    }
    RowLayout {
        Layout.fillWidth: true
        SettingText { text: Language.text("VRR только в полном экране") }
        VisageSwitch { id: fullscreenVrr; enabled: !job.running }
    }

    SettingButton {
        text: Language.text("Применить")
        filled: true
        enabled: root.values.length > 0 && !job.running
        onClicked: {
            root.message = "";
            job.start(["desktop", "layout"].concat(root.values.map(value => String(value)),
                [["never", "always", "on-overflow"][center.currentIndex], String(widthPercent.value), String(animation.value),
                 transparentBackdrop.checked ? "1" : "0", fullscreenVrr.checked ? "1" : "0"]));
        }
    }

    Text {
        Layout.fillWidth: true
        text: job.running ? Language.text("Загрузка…") : root.message
        color: Theme.textSecondary
        wrapMode: Text.Wrap
    }
}
