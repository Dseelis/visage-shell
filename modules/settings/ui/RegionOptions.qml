import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils

ColumnLayout {
    id: root
    spacing: Theme.spacing.sm
    property var region: ({locales: [], current: ""})
    property string error: ""

    Component.onCompleted: regionJob.start(["region"])
    DesktopSettingsJob {
        id: regionJob
        onSucceeded: result => { root.region = result; root.error = ""; }
        onFailed: message => root.error = message
    }
    SettingText { text: Language.text("Форматы региона для следующего входа") }
    VisageComboBox {
        Layout.fillWidth: true
        model: root.region.locales
        currentIndex: model.indexOf(root.region.current)
        enabled: !regionJob.running && model.length > 0
        onActivated: index => regionJob.start(["region", model[index]])
    }
    SettingText { visible: !!root.error; text: root.error; color: Theme.error }
}
