import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import qs.core.config
import qs.core.theme
import qs.core.utils

ColumnLayout {
    id: root
    required property string label
    required property string value
    property string placeholder: ""
    property bool busy: false
    property var browsedFolder: null
    property string browserError: ""
    readonly property string home: Quickshell.env("HOME")
    signal chosen(string path)

    spacing: Theme.spacing.sm
    onValueChanged: if (field) field.text = value

    function browse(path) {
        browserError = "";
        folders.start(["list-folders", path]);
    }

    DesktopSettingsJob {
        id: folders
        onSucceeded: result => root.browsedFolder = result
        onFailed: message => root.browserError = message
    }

    SettingText {
        text: root.label
        color: Theme.textPrimary
        font.weight: Font.DemiBold
    }

    RowLayout {
        Layout.fillWidth: true
        VisageTextField {
            id: field
            Layout.fillWidth: true
            text: root.value
            placeholderText: root.placeholder
            font.family: Theme.fontMono
            enabled: !root.busy
            Accessible.name: root.label
            onAccepted: root.chosen(text.trim())
        }
        SettingButton {
            text: Language.text(browser.visible ? "Закрыть" : "Выбрать папку")
            enabled: !root.busy && !folders.running
            onClicked: {
                if (!browser.visible)
                    root.browse(root.value || root.home);
                browser.visible = !browser.visible;
            }
        }
        SettingButton {
            text: Language.text("Сохранить")
            enabled: !root.busy && field.text.trim() !== root.value
            onClicked: root.chosen(field.text.trim())
        }
    }

    RowLayout {
        Layout.fillWidth: true
        SettingButton {
            quiet: true
            text: Language.text("По умолчанию")
            enabled: !root.busy
            onClicked: {
                field.text = "";
                root.chosen("");
            }
        }
    }

    ColumnLayout {
        id: browser
        visible: false
        Layout.fillWidth: true
        spacing: Theme.spacing.xs

        RowLayout {
            Layout.fillWidth: true
            SettingButton {
                symbol: "back"
                quiet: true
                Accessible.name: Language.text("Родительская папка")
                enabled: !folders.running && !!root.browsedFolder?.parent
                onClicked: root.browse(root.browsedFolder.parent)
            }
            SettingText {
                text: root.browsedFolder?.path ?? ""
                elide: Text.ElideMiddle
                maximumLineCount: 1
            }
            SettingButton {
                text: Language.text("Использовать эту папку")
                enabled: !!root.browsedFolder && !root.busy && !folders.running && !root.browserError
                onClicked: {
                    const path = root.browsedFolder.path;
                    browser.visible = false;
                    field.text = path;
                    root.chosen(path);
                }
            }
        }

        SettingText {
            visible: !!text
            text: root.browserError || (folders.running ? Language.text("Загрузка…") : "")
            color: root.browserError ? Theme.error : Theme.textSecondary
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(190, Math.max(30, count * 32))
            model: browser.visible ? root.browsedFolder?.entries ?? [] : []
            clip: true
            ScrollBar.vertical: ScrollBar {}
            delegate: SettingButton {
                required property var modelData
                width: ListView.view.width
                implicitHeight: 32
                quiet: true
                textAlignment: Text.AlignLeft
                text: modelData.name
                enabled: !folders.running
                onClicked: root.browse(modelData.path)
            }
        }
    }
}
