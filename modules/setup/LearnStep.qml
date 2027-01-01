import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../settings/ui" as Ui

ColumnLayout {
    id: root
    property var bindings: []
    property string error: ""
    spacing: Theme.spacing.sm
    Component.onCompleted: job.start(["setup-bindings"])
    DesktopSettingsJob {
        id: job
        onSucceeded: result => root.bindings = result
        onFailed: message => root.error = message
    }

    Ui.SettingText {
        text: Language.text("Обзор показывает окна и рабочие пространства. При переключении колонок Niri прокручивает рабочее пространство горизонтально.")
    }
    Repeater {
        model: root.bindings
        Ui.SettingsCard {
            id: card
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: Math.max(40, bindingLabel.implicitHeight + 16)
            RowLayout {
                anchors.fill: parent
                anchors.margins: 8
                Ui.SettingText {
                    id: bindingLabel
                    text: Language.text(card.modelData.title)
                    color: Theme.onSurface
                }
                Ui.SettingText {
                    Layout.fillWidth: false
                    text: card.modelData.key
                    font.family: Theme.fontMono
                    color: Theme.primary
                }
            }
        }
    }
    Ui.SettingText {
        visible: !job.running && !root.bindings.length
        text: root.error || Language.text("Подходящие сочетания не найдены в активной конфигурации Niri.")
    }
}
