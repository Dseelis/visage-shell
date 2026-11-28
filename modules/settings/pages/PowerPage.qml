import QtQuick
import qs.core.config
import QtQuick.Layouts
import QtQuick.Controls.Material
import qs.core.services
import qs.core.utils
import "../ui"
import qs.core.theme

ColumnLayout {
    id: root
    spacing: Theme.spacing.lg

    property string currentProfile: ""
    property var profiles: []
    property string profilesError: ""
    property int chargeLimit: -1
    property int savedChargeLimit: -1
    property string chargeError: ""
    property bool chargeProbed: false

    function setPowerProfile(profile) {
        profileJob.start(["power-profiles", profile]);
    }

    Component.onCompleted: {
        chargeJob.start(["charge"]);
        profileJob.start(["power-profiles"]);
    }

    BatteryStatus { Layout.fillWidth: true }

    DesktopSettingsJob {
        id: profileJob
        script: "settings-services.py"
        onSucceeded: result => {
            root.currentProfile = result.current;
            root.profiles = result.profiles;
            root.profilesError = result.available ? "" : Language.text("Профили питания недоступны");
        }
        onFailed: message => root.profilesError = message
    }

    DesktopSettingsJob {
        id: chargeJob
        script: "power-display.py"
        onSucceeded: result => {
            root.chargeProbed = true;
            root.chargeLimit = result.limit ?? -1;
            root.savedChargeLimit = result.saved ?? -1;
            customLimit.value = Math.max(1, root.chargeLimit);
            root.chargeError = "";
        }
        onFailed: message => {
            root.chargeProbed = true;
            root.chargeError = message;
        }
    }

    // Профиль питания
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: profCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.md
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: profCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: Theme.spacing.lg
            }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Режим производительности")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Theme.fontWeight.medium
            }

            SettingText { visible: !!root.profilesError; text: root.profilesError }
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Repeater {
                    model: [
                        { id: "power-saver",  label: Language.text("Энергосбережение") },
                        { id: "balanced",     label: Language.text("Сбалансированный") },
                        { id: "performance",  label: Language.text("Производительность") }
                    ].filter(profile => root.profiles.includes(profile.id))
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool active: root.currentProfile === modelData.id

                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: Theme.radius.full
                        color: active ? Theme.accentContainer
                             : pMouse.containsMouse ? Theme.interactiveHover : Theme.surface
                        border.width: Theme.borderWidth
                        border.color: active ? Theme.accent : Theme.borderSubtle

                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: active ? Theme.onAccentContainer : Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.sm
                            font.weight: active ? Theme.fontWeight.medium : Theme.fontWeight.regular
                        }
                        MouseArea {
                            id: pMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.setPowerProfile(modelData.id)
                        }
                    }
                }
            }
        }
    }

    // Максимальный заряд аккумулятора
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: batCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.md
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: batCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: Theme.spacing.lg
            }
            spacing: Theme.spacing.sm

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: Language.text("Максимальный заряд аккумулятора")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                    font.weight: Theme.fontWeight.medium
                }
                Text {
                    visible: root.chargeLimit >= 0
                    text: root.chargeLimit + "%"
                    color: Theme.accent
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSize.md
                    font.weight: Theme.fontWeight.bold
                }
            }

            Text {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: root.chargeError || (chargeJob.running ? Language.text("Загрузка…")
                    : root.chargeProbed && root.chargeLimit < 0 ? Language.text("Контроллер батареи не предоставляет лимит заряда.")
                    : root.savedChargeLimit >= 0 ? Language.text("Сохранённый лимит") + " · " + root.savedChargeLimit + "%"
                    : Language.text("Выберите лимит и подтвердите установку службы через Polkit."))
                color: Theme.textTertiary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.xs
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.chargeLimit >= 0
                spacing: Theme.spacing.sm

                Repeater {
                    model: [60, 80, 90, 100]
                    SettingButton {
                        required property int modelData
                        Layout.fillWidth: true
                        selected: root.chargeLimit === modelData
                        text: modelData + "%"
                        enabled: !chargeJob.running
                        onClicked: chargeJob.start(["charge", String(modelData)])
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.chargeLimit >= 0
                enabled: !chargeJob.running

                VisageSpinBox {
                    id: customLimit
                    from: 1
                    to: 100
                    value: 100
                    editable: true
                    Accessible.name: Language.text("Максимальный заряд аккумулятора")
                    palette.base: Theme.surface
                    palette.text: Theme.textPrimary
                    palette.buttonText: Theme.textPrimary
                }

                SettingButton {
                    text: Language.text("Применить")
                    enabled: customLimit.value !== root.chargeLimit
                    onClicked: chargeJob.start(["charge", String(customLimit.value)])
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: lidControls.implicitHeight + 32
        radius: Theme.radius.lg
        color: Theme.surfaceVariant

        ColumnLayout {
            id: lidControls
            anchors.fill: parent
            anchors.margins: 16

            Text {
                text: Language.text("При закрытии крышки")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 15
            }

            VisageComboBox {
                id: lidChoice
                Layout.fillWidth: true
                textRole: "label"
                model: [
                    { key: "system", label: Language.text("Системное действие") },
                    { key: "suspend", label: Language.text("Спящий режим") },
                    { key: "hibernate", label: Language.text("Гибернация") },
                    { key: "ignore", label: Language.text("Продолжить работу") }
                ]
                currentIndex: model.findIndex(item => item.key === DeviceSettings.lidMode)
                onActivated: index => Config.appearance.set("power.lidMode", model[index].key)
                palette.base: Theme.surface
                palette.button: Theme.surfaceElevated
                palette.buttonText: Theme.textPrimary
                palette.text: Theme.textPrimary
            }

            Text {
                Layout.fillWidth: true
                visible: DeviceSettings.lidMode !== "system" || DeviceSettings.lidError.length > 0
                text: DeviceSettings.lidError ? Language.text(DeviceSettings.lidError)
                    : DeviceSettings.lidActive ? Language.text("Действие для крышки активно")
                    : Language.text("Загрузка…")
                color: DeviceSettings.lidError ? Theme.error : Theme.textSecondary
                wrapMode: Text.Wrap
            }
        }
    }
}
