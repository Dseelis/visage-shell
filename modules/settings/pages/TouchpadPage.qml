import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property var state: null
    property string error: ""

    Component.onCompleted: job.start(["touchpad"])

    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => {
            root.state = result;
            root.error = "";
            tap.checked = result.tap;
            natural.checked = result.natural;
            speed.value = result.speed;
            numlock.checked = result.numlock;
            delay.value = result.delay;
            rate.value = result.rate;
        }
        onFailed: message => root.error = message
    }

    // Card: Touchpad
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: tpCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: tpCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.md

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: Language.text("Касание для щелчка")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                    font.weight: Font.Medium
                }
                VisageSwitch {
                    id: tap
                    enabled: !!root.state
                    Accessible.name: Language.text("Касание для щелчка")
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: Language.text("Естественная прокрутка")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                    font.weight: Font.Medium
                }
                VisageSwitch {
                    id: natural
                    enabled: !!root.state
                    Accessible.name: Language.text("Естественная прокрутка")
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    text: Language.text("Скорость указателя") + " · " + Math.round(speed.value)
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                    font.weight: Font.Medium
                }

                Slider {
                    id: speed
                    Layout.fillWidth: true
                    from: -100
                    to: 100
                    stepSize: 1
                    enabled: !!root.state
                    palette.highlight: Theme.accent
                }

                RowLayout {
                    Layout.fillWidth: true
                    SettingText { text: "-100"; font.pixelSize: Theme.fontSize.xs }
                    SettingText { text: "0"; horizontalAlignment: Text.AlignHCenter; font.pixelSize: Theme.fontSize.xs }
                    SettingText { text: "+100"; horizontalAlignment: Text.AlignRight; font.pixelSize: Theme.fontSize.xs }
                }
            }
        }
    }

    // Card: Keyboard repeat & NumLock
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: kbCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: kbCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.md

            Text {
                text: Language.text("Повтор клавиш и NumLock")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            RowLayout {
                Layout.fillWidth: true
                SettingText { text: Language.text("Задержка, мс"); color: Theme.textPrimary }
                VisageSpinBox { id: delay; from: 100; to: 2000; stepSize: 25; editable: true }
            }

            RowLayout {
                Layout.fillWidth: true
                SettingText { text: Language.text("Повторов в секунду"); color: Theme.textPrimary }
                VisageSpinBox { id: rate; from: 1; to: 100; editable: true }
            }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: "NumLock"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                    font.weight: Font.Medium
                }
                VisageSwitch {
                    id: numlock
                    enabled: !!root.state
                    Accessible.name: "NumLock"
                }
            }
        }
    }

    // Actions row
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        SettingButton {
            text: Language.text("Применить")
            filled: true
            enabled: !!root.state && !job.running
            onClicked: job.start(["touchpad", "set", tap.checked ? "1" : "0", natural.checked ? "1" : "0",
                                  String(Math.round(speed.value)), String(delay.value), String(rate.value), numlock.checked ? "1" : "0"])
        }

        SettingButton {
            text: Language.text("Сброс")
            enabled: !job.running
            onClicked: job.start(["touchpad", "reset"])
        }

        SettingText {
            text: root.error
            visible: !!text
            color: Theme.error
        }
    }
}
