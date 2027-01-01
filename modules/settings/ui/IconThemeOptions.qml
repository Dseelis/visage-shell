import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils

ColumnLayout {
    id: root
    property var icons: ({themes: [], current: ""})
    property string error: ""
    readonly property bool busy: iconsJob.running && !!icons.current
    spacing: Theme.spacing.sm

    Component.onCompleted: iconsJob.start(["icons"])
    DesktopSettingsJob {
        id: iconsJob
        onSucceeded: result => { root.icons = result; root.error = ""; }
        onFailed: message => root.error = message
    }

    SettingText { text: Language.text("Тема иконок приложений GTK") }
    VisageComboBox {
        Layout.fillWidth: true
        model: root.icons.themes
        currentIndex: model.indexOf(root.icons.current)
        enabled: !iconsJob.running && model.length > 0
        onActivated: index => iconsJob.start(["icons", model[index]])
    }
    SettingText { visible: !!root.error; text: root.error; color: Theme.error }
}
