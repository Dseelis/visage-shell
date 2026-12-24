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

    property bool ready: false
    property string message: ""
    property bool flatProfile: false

    Component.onCompleted: job.start(["desktop"])

    DesktopSettingsJob {
        id: job
        onSucceeded: result => {
            if (root.ready)
                root.message = Language.text("Настройки сохранены");
            root.flatProfile = result.mouse[0] === "flat";
            speed.value = result.mouse[1];
            scroll.checked = !!result.mouse[2];
            root.ready = true;
        }
        onFailed: message => root.message = message
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: cardCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: cardCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.md

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Text {
                    text: Language.text("Ускорение указателя")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                    font.weight: Font.Medium
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    SettingButton {
                        Layout.fillWidth: true
                        text: Language.text("С ускорением")
                        selected: !root.flatProfile
                        enabled: root.ready && !job.running
                        onClicked: root.flatProfile = false
                    }

                    SettingButton {
                        Layout.fillWidth: true
                        text: Language.text("Без ускорения")
                        selected: root.flatProfile
                        enabled: root.ready && !job.running
                        onClicked: root.flatProfile = true
                    }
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

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: Language.text("Скорость указателя") + " · " + Math.round(speed.value)
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                        font.weight: Font.Medium
                    }

                    SettingButton {
                        text: Language.text("Сброс")
                        visible: Math.round(speed.value) !== 0
                        enabled: root.ready && !job.running
                        onClicked: speed.value = 0
                    }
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

                RowLayout {
                    Layout.fillWidth: true
                    SettingText { text: "-100"; font.pixelSize: Theme.fontSize.xs }
                    SettingText { text: "0"; horizontalAlignment: Text.AlignHCenter; font.pixelSize: Theme.fontSize.xs }
                    SettingText { text: "+100"; horizontalAlignment: Text.AlignRight; font.pixelSize: Theme.fontSize.xs }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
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
                    id: scroll
                    enabled: root.ready && !job.running
                    Accessible.name: Language.text("Естественная прокрутка")
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.md

                SettingButton {
                    text: Language.text("Применить")
                    filled: true
                    enabled: root.ready && !job.running
                    onClicked: {
                        root.message = "";
                        job.start(["desktop", "mouse", root.flatProfile ? "flat" : "adaptive",
                                   String(Math.round(speed.value)), scroll.checked ? "1" : "0"]);
                    }
                }

                SettingText {
                    text: job.running ? Language.text("Загрузка…") : root.message
                    color: Theme.textSecondary
                }
            }
        }
    }
}
