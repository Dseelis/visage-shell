import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    readonly property var defaultSections: Config.defaultControlSections
    readonly property var sectionLabels: ({
        "header": "Часы и кнопки действий",
        "toggles": "Быстрые переключатели",
        "sliders": "Громкость и яркость",
        "media": "Плеер (обложка и волна)",
        "calendar": "Календарь",
        "notifications": "История уведомлений"
    })
    readonly property var toggleOptions: [
        { id: "wifi", label: "Wi-Fi" },
        { id: "bluetooth", label: "Bluetooth" },
        { id: "dnd", label: "Не беспокоить" },
        { id: "theme", label: "Тема и акцент" },
        { id: "microphone", label: "Микрофон" },
        { id: "screen", label: "Снимок экрана" }
    ]

    readonly property var sections: Config.appearance.get("controls.sections", defaultSections)
    readonly property var hiddenSections: Config.appearance.get("controls.hidden", [])
    readonly property var enabledToggles: Config.appearance.get("controls.toggles", Config.defaultControlToggles)
    readonly property bool blockInGames: Config.appearance.get("controls.blockInGames", true)
    readonly property int notificationLimit: Config.appearance.get("controls.notificationLimit", 15)

    function moveSection(index, delta) {
        const target = index + delta;
        if (target < 0 || target >= sections.length)
            return;
        const copy = sections.slice();
        const item = copy.splice(index, 1)[0];
        copy.splice(target, 0, item);
        Config.appearance.set("controls.sections", copy);
    }

    function setSectionVisible(id, visible) {
        const copy = hiddenSections.filter(x => x !== id);
        if (!visible)
            copy.push(id);
        Config.appearance.set("controls.hidden", copy);
    }

    function setToggleEnabled(id, enabled) {
        const copy = enabledToggles.filter(x => x !== id);
        if (enabled)
            copy.push(id);
        Config.appearance.set("controls.toggles", copy);
    }

    function resetControls() {
        Config.appearance.set("controls", {
            sections: defaultSections.slice(),
            hidden: [],
            toggles: Config.defaultControlToggles.slice(),
            blockInGames: true,
            notificationLimit: 15
        });
    }

    DesktopAppearancePreview {
        Layout.fillWidth: true
        sample: "controls"
    }

    // Блокировка в играх
    SettingsCard {
        Layout.fillWidth: true
        implicitHeight: gameRow.implicitHeight + 24

        RowLayout {
            id: gameRow
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 16; rightMargin: 16 }
            spacing: Theme.spacing.md

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: Language.text("Блокировать открытие в играх")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                    font.weight: Font.Medium
                }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: Language.text("Клавиша Mod не будет открывать центр управления поверх полноэкранных игр")
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.xs
                }
            }

            VisageSwitch {
                checked: root.blockInGames
                onToggled: Config.appearance.set("controls.blockInGames", checked)
            }
        }
    }

    // Порядок и видимость секций
    SettingsCard {
        Layout.fillWidth: true
        implicitHeight: secCol.implicitHeight + 24

        ColumnLayout {
            id: secCol
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.bottomMargin: 4
                Text {
                    Layout.fillWidth: true
                    text: Language.text("Секции центра управления")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                    font.weight: Font.DemiBold
                }
                SettingButton {
                    text: Language.text("Сбросить")
                    onClicked: root.resetControls()
                }
            }

            Repeater {
                model: root.sections
                delegate: Rectangle {
                    required property string modelData
                    required property int index
                    readonly property bool isShown: !root.hiddenSections.includes(modelData)

                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: Theme.radius.sm
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: Theme.borderSubtle

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 8
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            text: Language.text(root.sectionLabels[modelData] || modelData)
                            color: isShown ? Theme.textPrimary : Theme.textTertiary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.sm
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            implicitWidth: 26
                            implicitHeight: 26
                            radius: Theme.radius.full
                            color: upMouse.containsMouse ? Theme.interactiveHover : "transparent"
                            opacity: index > 0 ? 1 : 0.3
                            Text { anchors.centerIn: parent; text: "▲"; color: Theme.textSecondary; font.pixelSize: 10 }
                            MouseArea {
                                id: upMouse
                                anchors.fill: parent
                                enabled: index > 0
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.moveSection(index, -1)
                            }
                        }

                        Rectangle {
                            implicitWidth: 26
                            implicitHeight: 26
                            radius: Theme.radius.full
                            color: dnMouse.containsMouse ? Theme.interactiveHover : "transparent"
                            opacity: index < root.sections.length - 1 ? 1 : 0.3
                            Text { anchors.centerIn: parent; text: "▼"; color: Theme.textSecondary; font.pixelSize: 10 }
                            MouseArea {
                                id: dnMouse
                                anchors.fill: parent
                                enabled: index < root.sections.length - 1
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.moveSection(index, 1)
                            }
                        }

                        VisageSwitch {
                            checked: isShown
                            onToggled: root.setSectionVisible(modelData, checked)
                        }
                    }
                }
            }
        }
    }

    // Быстрые переключатели
    SettingsCard {
        Layout.fillWidth: true
        implicitHeight: togCol.implicitHeight + 24

        ColumnLayout {
            id: togCol
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 8

            Text {
                Layout.leftMargin: 4
                text: Language.text("Кнопки быстрых переключателей")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 8
                columnSpacing: 8

                Repeater {
                    model: root.toggleOptions
                    delegate: SettingButton {
                        required property var modelData
                        Layout.fillWidth: true
                        text: Language.text(modelData.label)
                        selected: root.enabledToggles.includes(modelData.id)
                        onClicked: root.setToggleEnabled(modelData.id, !selected)
                    }
                }
            }
        }
    }

    // Лимит уведомлений
    SettingsCard {
        Layout.fillWidth: true
        implicitHeight: limRow.implicitHeight + 24

        RowLayout {
            id: limRow
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 16; rightMargin: 16 }
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: Language.text("Максимум уведомлений в истории")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.sm
                font.weight: Font.Medium
            }

            Repeater {
                model: [5, 10, 15, 30]
                delegate: SettingButton {
                    required property int modelData
                    text: String(modelData)
                    selected: root.notificationLimit === modelData
                    onClicked: Config.appearance.set("controls.notificationLimit", modelData)
                }
            }
        }
    }
}
