import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.components
import qs.core.config
import qs.core.theme
import qs.core.utils

// Значок батареи в панели. По клику открывает панель с зарядом (полоска, статус, время)
// и выбором режима питания.
Button {
    id: root

    property bool atBottom: false
    readonly property bool popupOpen: popup.visible

    readonly property var battery: UPower.displayDevice
    readonly property real charge: Math.max(0, Math.min(1, battery?.percentage ?? 0))
    readonly property int pct: Math.round(charge * 100)
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging
    readonly property bool full: battery?.state === UPowerDeviceState.FullyCharged
    readonly property bool low: pct <= 20 && UPower.onBattery
    readonly property color levelColor: low ? Theme.error
        : pct <= 40 && UPower.onBattery ? Theme.warning
        : charging || full ? Theme.success : Theme.primary
    readonly property int seconds: (UPower.onBattery ? battery?.timeToEmpty : battery?.timeToFull) ?? 0

    property string currentProfile: ""
    property var profiles: []
    property string profileError: ""
    property bool profilesLoaded: false

    readonly property var profileInfo: [
        { id: "power-saver", label: Language.text("Энергосбережение"), hint: Language.text("Дольше работает от аккумулятора") },
        { id: "balanced", label: Language.text("Сбалансированный"), hint: Language.text("Баланс скорости и расхода") },
        { id: "performance", label: Language.text("Производительность"), hint: Language.text("Максимум скорости, больше расход") }
    ]

    function duration(total) {
        const hours = Math.floor(total / 3600);
        const minutes = Math.floor(total % 3600 / 60);
        return (hours > 0 ? hours + Language.text(" ч ") : "") + minutes + Language.text(" мин");
    }

    function choose(id) {
        profileError = "";
        profileJob.start(["power-profiles", id]);
    }

    visible: battery?.ready === true && (battery.isLaptopBattery || charge > 0)
    property int itemHeight: 28
    property int iconSize: 18
    property int fontSize: Theme.fontSize.sm
    implicitHeight: itemHeight
    horizontalPadding: Math.max(6, Math.round(itemHeight * 0.34))
    verticalPadding: 0
    hoverEnabled: true
    Accessible.name: Language.text("Батарея") + ", " + pct + "%"
    onClicked: popup.toggle()
    Keys.onEscapePressed: popup.visible = false

    background: Rectangle {
        radius: Theme.radius.full
        color: popup.visible || root.hovered ? Theme.accentContainer : Theme.surfaceVariant
        Behavior on color { ColorAnimation { duration: Theme.duration.fast } }
    }

    contentItem: RowLayout {
        spacing: root.itemHeight <= 22 ? 4 : 6
        ShellIcon {
            name: "battery"
            size: root.iconSize
            color: root.low ? Theme.error : Theme.primary
        }
        Text {
            text: (root.charging ? "+" : "") + root.pct + "%"
            color: popup.visible || root.hovered ? Theme.onAccentContainer : Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: root.fontSize
            font.weight: Font.Medium
        }
    }

    DesktopSettingsJob {
        id: profileJob
        script: "settings-services.py"
        onSucceeded: result => {
            root.currentProfile = result.current;
            root.profiles = result.profiles;
            root.profilesLoaded = true;
            root.profileError = result.available ? "" : Language.text("Профили питания недоступны");
        }
        onFailed: message => {
            root.profilesLoaded = true;
            root.profileError = message;
        }
    }

    Connections {
        target: PowerProfiles
        enabled: popup.visible
        function onProfileChanged() { profileJob.start(["power-profiles"]); }
    }

    BarPopup {
        id: popup
        animatedContent: card

        target: root
        atBottom: root.atBottom
        popupWidth: 304
        popupHeight: card.implicitHeight
        visible: false

        onVisibleChanged: {
            if (visible) {
                card.forceActiveFocus();
                profileJob.start(["power-profiles"]);
            }
        }

        Rectangle {
            id: card
            anchors.fill: parent
            implicitHeight: column.implicitHeight + Theme.spacing.lg * 2
            radius: Theme.radius.xl
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: Theme.borderSubtle

            Keys.onEscapePressed: popup.visible = false

            ColumnLayout {
                id: column
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: Theme.spacing.lg
                }
                spacing: Theme.spacing.md

                // Заголовок и процент
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm
                    ShellIcon {
                        name: "battery"
                        size: 20
                        color: root.levelColor
                    }
                    Text {
                        Layout.fillWidth: true
                        text: Language.text("Батарея")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.lg
                        font.weight: Theme.fontWeight.bold
                    }
                    Text {
                        text: root.pct + "%"
                        color: root.levelColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.xxl
                        font.weight: Theme.fontWeight.bold
                    }
                }

                // Полоска заряда
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 12
                    radius: Theme.radius.full
                    color: Theme.surfaceElevated

                    Rectangle {
                        height: parent.height
                        width: parent.width * root.charge
                        radius: Math.min(width, height) / 2
                        color: root.levelColor
                        Behavior on width { NumberAnimation { duration: Theme.duration.normal; easing.type: Theme.easing } }
                    }
                }

                // Статус и оставшееся время
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text: root.full ? Language.text("Полностью заряжена")
                            : root.charging ? Language.text("Заряжается")
                            : UPower.onBattery ? Language.text("Работа от аккумулятора")
                            : Language.text("Подключено к питанию")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.md
                    }
                    Text {
                        visible: root.seconds > 0 && !root.full
                        Layout.fillWidth: true
                        text: (UPower.onBattery ? Language.text("Осталось") : Language.text("До полной зарядки"))
                            + " · " + root.duration(root.seconds)
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.borderSubtle
                }

                // Режим питания
                Text {
                    text: Language.text("Режим производительности")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                    font.weight: Theme.fontWeight.medium
                }

                Text {
                    visible: !root.profilesLoaded || !!root.profileError
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: root.profileError || Language.text("Загрузка…")
                    color: root.profileError ? Theme.error : Theme.textTertiary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Repeater {
                        model: root.profileInfo.filter(profile => root.profiles.includes(profile.id))

                        Button {
                            id: option
                            required property var modelData
                            readonly property bool active: root.currentProfile === modelData.id

                            Layout.fillWidth: true
                            implicitHeight: 48
                            horizontalPadding: Theme.spacing.md
                            verticalPadding: 0
                            enabled: !profileJob.running
                            hoverEnabled: true
                            Accessible.name: modelData.label
                            Accessible.description: modelData.hint
                            Accessible.checked: active
                            Accessible.checkable: true
                            onClicked: root.choose(modelData.id)

                            background: Rectangle {
                                radius: Theme.radius.md
                                color: option.active ? Theme.accentContainer
                                    : option.hovered ? Theme.interactiveHover : Theme.surfaceVariant
                                border.width: Theme.borderWidth
                                border.color: option.active ? Theme.accent : Theme.borderSubtle
                            }

                            contentItem: RowLayout {
                                spacing: Theme.spacing.md

                                Rectangle {
                                    implicitWidth: 16
                                    implicitHeight: 16
                                    radius: 8
                                    color: "transparent"
                                    border.width: 2
                                    border.color: option.active ? Theme.primary : Theme.textTertiary
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 8
                                        height: 8
                                        radius: 4
                                        color: Theme.primary
                                        visible: option.active
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text {
                                        Layout.fillWidth: true
                                        text: option.modelData.label
                                        color: option.active ? Theme.onAccentContainer : Theme.textPrimary
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize.md
                                        font.weight: option.active ? Theme.fontWeight.medium : Theme.fontWeight.regular
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: option.modelData.hint
                                        color: option.active ? Theme.onAccentContainer : Theme.textSecondary
                                        opacity: 0.8
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize.xs
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
