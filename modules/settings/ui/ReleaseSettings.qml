import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils

ColumnLayout {
    id: root
    readonly property string version: Config.version
    property var release: null
    property string updateError: ""

    DesktopSettingsJob {
        id: updates
        onSucceeded: result => root.release = result
        onFailed: message => root.updateError = message
    }

    Text {
        text: Language.text("Обновления Visage Shell")
        font.family: Theme.fontFamily
        font.pixelSize: 16
        color: Theme.textPrimary
    }

    SettingButton {
        text: Language.text("Проверить обновления")
        filled: true
        enabled: !updates.running
        onClicked: {
            root.release = null;
            root.updateError = "";
            updates.start(["check-updates", root.version.split(/\s+/)[0]]);
        }
    }

    Text {
        Layout.fillWidth: true
        text: root.updateError || (updates.running ? Language.text("Проверка обновлений…")
            : root.release?.status === "empty" ? Language.text("Опубликованных релизов пока нет.")
            : root.release?.status === "available" ? Language.text("Доступна версия") + " " + root.release.version
            : root.release?.status === "current" ? Language.text("Установлена актуальная версия") : "")
        visible: text.length > 0
        color: root.updateError ? Theme.error : Theme.textSecondary
        wrapMode: Text.Wrap
    }

    SettingButton {
        visible: root.release?.status === "available"
        text: Language.text("Открыть релиз")
        onClicked: Qt.openUrlExternally(root.release.url)
    }

    SettingText {
        visible: !!root.release?.notes
        text: Language.text("Список изменений") + "\n" + (root.release?.notes || "")
    }

}
