import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: 12

    property var state: null
    property string error: ""
    readonly property bool busy: job.running || installer.running

    Component.onCompleted: job.start(["cursor-theme"])

    VisageComboBox {
        Layout.fillWidth: true
        Accessible.name: Language.text("Тема курсора")
        model: [Language.text("Системный"), "Bibata Modern Ice"]
        currentIndex: root.state?.theme === "bibata" ? 1 : 0
        enabled: !!root.state && !root.busy
        onActivated: index => {
            // Keep showing the applied theme during installation or a failed change.
            currentIndex = Qt.binding(() => root.state?.theme === "bibata" ? 1 : 0);
            root.error = "";
            job.start(["cursor-theme", index === 1 ? "bibata" : "system"]);
        }
    }

    RowLayout {
        Layout.fillWidth: true
        SettingText {
            Layout.fillWidth: true
            text: Language.text("Размер курсора, px")
        }
        VisageSpinBox {
            id: cursorSize
            from: 8
            to: 128
            editable: true
            value: 24
            enabled: !!root.state && !root.busy
            Accessible.name: Language.text("Размер курсора, px")
        }
        SettingButton {
            text: Language.text("Применить")
            enabled: !!root.state && !root.busy && cursorSize.value !== root.state.size
            onClicked: {
                root.error = "";
                job.start(["cursor-theme", "size", String(cursorSize.value)]);
            }
        }
        SettingButton {
            text: Language.text("Системный размер")
            enabled: !!root.state?.customSize && !root.busy
            onClicked: {
                root.error = "";
                job.start(["cursor-theme", "size", "default"]);
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: text !== ""
        wrapMode: Text.Wrap
        color: root.error ? Theme.error : Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize.md
        text: root.error || (installer.running ? Language.text("Установка Bibata в терминале…")
            : job.running ? Language.text("Загрузка…") : root.state && !root.state.installed
            ? Language.text("Bibata Modern Ice установится из AUR при выборе.") : "")
    }

    DesktopSettingsJob {
        id: job
        onSucceeded: result => {
            root.state = result;
            cursorSize.value = result.size;
            if (result.installCommand) {
                installer.command = result.installCommand;
                installer.running = true;
            }
        }
        onFailed: message => root.error = message
    }

    Process {
        id: installer
        onExited: job.start(["cursor-theme", "apply-installed"])
    }
}
