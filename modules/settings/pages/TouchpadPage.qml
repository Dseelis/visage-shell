import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: 10
    property var state: null
    property string error: ""
    Component.onCompleted: job.start(["touchpad"])
    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => {
            root.state = result; root.error = "";
            tap.checked = result.tap; natural.checked = result.natural; speed.value = result.speed;
            numlock.checked = result.numlock; delay.value = result.delay; rate.value = result.rate;
        }
        onFailed: message => root.error = message
    }
    VisageSwitch { id: tap; text: Language.text("Касание для щелчка"); enabled: !!root.state }
    VisageSwitch { id: natural; text: Language.text("Естественная прокрутка"); enabled: !!root.state }
    SettingText { text: Language.text("Скорость указателя") + " · " + speed.value }
    Slider { id: speed; Layout.fillWidth: true; from: -100; to: 100; stepSize: 1; enabled: !!root.state }
    SettingText { text: Language.text("Повтор клавиш и NumLock") }
    RowLayout {
        SettingText { text: Language.text("Задержка, мс") }
        VisageSpinBox { id: delay; from: 100; to: 2000; stepSize: 25; editable: true }
    }
    RowLayout {
        SettingText { text: Language.text("Повторов в секунду") }
        VisageSpinBox { id: rate; from: 1; to: 100; editable: true }
    }
    VisageSwitch { id: numlock; text: "NumLock"; enabled: !!root.state }
    RowLayout {
        SettingButton {
            text: Language.text("Применить"); enabled: !!root.state && !job.running
            onClicked: job.start(["touchpad", "set", tap.checked ? "1" : "0", natural.checked ? "1" : "0",
                                  String(speed.value), String(delay.value), String(rate.value), numlock.checked ? "1" : "0"])
        }
        SettingButton { text: Language.text("Сброс"); enabled: !job.running; onClicked: job.start(["touchpad", "reset"]) }
    }
    SettingText { text: root.error; visible: !!text }
}
