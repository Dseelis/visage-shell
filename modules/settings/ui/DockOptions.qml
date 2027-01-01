import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.components
import qs.core.config
import qs.core.theme

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    readonly property var settings: Config.appearance.get("bar", {})

    function setOption(key, value) {
        Config.appearance.set("bar." + key, value);
    }

    DesktopAppearancePreview {
        Layout.fillWidth: true
        sample: "dock"
        barSettings: root.settings
    }

    SettingsCard {
        Layout.fillWidth: true
        implicitHeight: options.implicitHeight + 28

        ColumnLayout {
            id: options
            anchors.fill: parent
            anchors.margins: 14
            spacing: Theme.spacing.md

            VisageSwitch {
                text: Language.text("Показывать док")
                checked: root.settings.dockEnabled ?? false
                onToggled: root.setOption("dockEnabled", checked)
            }

            RowLayout {
                Layout.fillWidth: true
                SettingText {
                    Layout.fillWidth: true
                    text: Language.text("Размер дока") + " · " + Math.round(sizeSlider.value)
                }
                M3Slider {
                    id: sizeSlider
                    Layout.fillWidth: true
                    from: 30
                    to: 80
                    stepSize: 1
                    value: root.settings.dockSize ?? 42
                    Accessible.name: Language.text("Размер дока")
                    onMoved: root.setOption("dockSize", Math.round(value))
                }
            }

            SettingText {
                text: Language.text("Расположение дока")
                color: Theme.textPrimary
            }

            RowLayout {
                Layout.fillWidth: true
                Repeater {
                    model: [{ side: "top", title: "Сверху" }, { side: "bottom", title: "Снизу" }]
                    Button {
                        id: position
                        required property var modelData
                        readonly property bool selected: (root.settings.dockSide ?? "bottom") === modelData.side
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: 132
                        padding: 7
                        hoverEnabled: true
                        text: Language.text(modelData.title)
                        onClicked: root.setOption("dockSide", modelData.side)

                        contentItem: ColumnLayout {
                            spacing: 4
                            DesktopAppearancePreview {
                                Layout.fillWidth: true
                                compact: true
                                sample: "dock"
                                barSettings: Object.assign({}, root.settings, {dockSide: position.modelData.side})
                            }
                            SettingText {
                                horizontalAlignment: Text.AlignHCenter
                                text: position.text
                                color: position.selected ? Theme.onAccentContainer : Theme.textPrimary
                            }
                        }
                        background: Rectangle {
                            radius: Theme.radius.lg
                            color: position.selected ? Theme.accentContainer
                                : position.hovered ? Theme.surfaceElevated : Theme.surfaceVariant
                            border.width: position.visualFocus || position.selected ? 2 : Theme.borderWidth
                            border.color: position.visualFocus || position.selected ? Theme.primary : Theme.borderSubtle
                        }
                    }
                }
            }

            SettingText {
                text: Language.text("Выравнивание дока")
                color: Theme.textPrimary
            }

            Flow {
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: [
                        { alignment: "left", title: "Слева" },
                        { alignment: "center", title: "По центру" },
                        { alignment: "right", title: "Справа" }
                    ]
                    SettingButton {
                        required property var modelData
                        selected: (root.settings.dockAlignment ?? "center") === modelData.alignment
                        text: Language.text(modelData.title)
                        onClicked: root.setOption("dockAlignment", modelData.alignment)
                    }
                }
            }
        }
    }
}
