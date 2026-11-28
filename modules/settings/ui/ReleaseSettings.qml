import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Material
import qs.core.config
import qs.core.theme
import qs.core.utils

ColumnLayout {
    id: root
    readonly property string version: "v0.1rc"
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

    RowLayout {
        Layout.fillWidth: true
        VisageTextField {
            id: repository
            Layout.fillWidth: true
            text: Config.appearance.get("updates.repository", "")
            placeholderText: Language.text("Репозиторий GitHub: владелец/проект")
            Accessible.name: placeholderText
            enabled: !updates.running
            palette.base: Theme.surfaceVariant
            palette.text: Theme.textPrimary
            palette.placeholderText: Theme.textSecondary
        }
        SettingButton {
            text: Language.text("Проверить обновления")
            filled: true
            enabled: repository.text.trim().length > 0 && !updates.running
            onClicked: {
                const repo = repository.text.trim();
                Config.appearance.set("updates.repository", repo);
                root.release = null;
                root.updateError = "";
                updates.start(["check-updates", repo, root.version]);
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: root.updateError || (updates.running ? Language.text("Проверка обновлений…")
            : !repository.text.trim() ? Language.text("Репозиторий обновлений пока не подключён.")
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
