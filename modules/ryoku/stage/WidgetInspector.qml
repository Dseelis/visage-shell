pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.components
import qs.core.config
import qs.core.theme
import qs.modules.settings.ui as Ui
import "../desktop/Singletons" as Widgets

ScrollView {
    id: root
    required property string monitor
    required property string widget
    signal changeRequested(var fields)
    signal removeRequested()

    readonly property bool locked: !!value("Locked")
    contentWidth: availableWidth
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
    clip: true

    function value(field) {
        return Widgets.Config.get(widget + field, monitor);
    }

    ColumnLayout {
        width: root.availableWidth
        spacing: 8

        Ui.VisageSwitch {
            Layout.fillWidth: true
            text: Language.text("Закрепить")
            checked: root.locked
            onToggled: root.changeRequested({Locked: checked})
        }

        Ui.SettingText { text: Language.text("Размер") }
        Ui.VisageSpinBox {
            Layout.fillWidth: true
            enabled: !root.locked
            from: 50; to: 250; stepSize: 5
            value: Math.round((root.value("Scale") ?? 1) * 100)
            onValueModified: root.changeRequested({Scale: value / 100})
            textFromValue: value => value + "%"
        }

        Ui.SettingText { text: Language.text("Расположение") }
        Ui.VisageComboBox {
            Layout.fillWidth: true
            enabled: !root.locked
            readonly property var positions: ["free", "top-left", "top-right", "center", "center-left", "center-right", "bottom-left", "bottom-right"]
            model: ["Свободное", "Сверху слева", "Сверху справа", "По центру", "Слева", "Справа", "Снизу слева", "Снизу справа"].map(text => Language.text(text))
            currentIndex: positions.indexOf(root.value("Anchor"))
            onActivated: index => root.changeRequested({Anchor: positions[index]})
        }

        Ui.SettingText { text: Language.text("Подложка") }
        Ui.VisageComboBox {
            Layout.fillWidth: true
            readonly property var backings: ["none", "card", "glass"]
            model: ["Без подложки", "Карточка", "Стекло"].map(text => Language.text(text))
            currentIndex: backings.indexOf(root.value("Bg"))
            onActivated: index => root.changeRequested({Bg: backings[index]})
        }

        TonalButton {
            Layout.fillWidth: true
            text: Language.text("Убрать виджет")
            symbol: "close"
            onClicked: root.removeRequested()
        }
    }
}
