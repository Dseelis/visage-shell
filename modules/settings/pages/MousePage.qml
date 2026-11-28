import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: 12
    property bool ready: false
    property string message: ""

    Component.onCompleted: job.start(["desktop"])

    DesktopSettingsJob {
        id: job
        onSucceeded: result => {
            if (root.ready)
                root.message = Language.text("Настройки сохранены");
            profile.currentIndex = result.mouse[0] === "flat" ? 1 : 0;
            speed.value = result.mouse[1];
            scroll.checked = !!result.mouse[2];
            root.ready = true;
        }
        onFailed: message => root.message = message
    }

    Text {
        text: Language.text("Ускорение указателя")
        color: Theme.textPrimary
        font.family: Theme.fontFamily
    }

    VisageComboBox {
        id: profile
        Layout.fillWidth: true
        model: [Language.text("С ускорением"), Language.text("Без ускорения")]
        enabled: root.ready && !job.running
        palette.base: Theme.surface
        palette.button: Theme.surfaceVariant
        palette.buttonText: Theme.textPrimary
        palette.text: Theme.textPrimary
    }

    Text {
        text: Language.text("Скорость указателя") + " · " + speed.value
        color: Theme.textPrimary
        font.family: Theme.fontFamily
    }

    Slider {
        id: speed
        Layout.fillWidth: true
        from: -100
        to: 100
        stepSize: 1
        enabled: root.ready && !job.running
        palette.highlight: Theme.accent
        Accessible.name: Language.text("Скорость указателя")
    }

    VisageSwitch {
        id: scroll
        text: Language.text("Естественная прокрутка")
        enabled: root.ready && !job.running
        palette.windowText: Theme.textPrimary
        palette.highlight: Theme.accent
    }

    SettingButton {
        text: Language.text("Применить")
        filled: true
        enabled: root.ready && !job.running
        onClicked: {
            root.message = "";
            job.start(["desktop", "mouse", profile.currentIndex === 1 ? "flat" : "adaptive",
                       String(speed.value), scroll.checked ? "1" : "0"]);
        }
    }

    Text {
        Layout.fillWidth: true
        text: job.running ? Language.text("Загрузка…") : root.message
        color: Theme.textSecondary
        wrapMode: Text.Wrap
    }
}
