import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core.config
import qs.core.theme
import "../../../core/config/BarAppearance.js" as Appearance

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property string section: "style"
    readonly property var settings: Config.appearance.get("bar", {})
    readonly property var hiddenMonitors: settings.hiddenMonitors ?? []

    function setOption(key, value) {
        Config.appearance.set("bar." + key, value);
    }

    function applyPreset(values) {
        Config.appearance.set("bar", Object.assign({}, settings, values));
    }

    BarPreview {
        Layout.fillWidth: true
        settings: root.settings
    }

    GridLayout {
        Layout.fillWidth: true
        columns: width >= 400 ? 3 : 1
        rowSpacing: 4
        columnSpacing: 6
        Repeater {
            model: [
                { key: "style", title: "Внешний вид", icon: "appearance" },
                { key: "widgets", title: "Виджеты", icon: "applications" },
                { key: "placement", title: "Расположение", icon: "system" }
            ]
            SettingButton {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                symbol: modelData.icon
                text: Language.text(modelData.title)
                selected: root.section === modelData.key
                filled: selected
                onClicked: root.section = modelData.key
            }
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: root.section === "style" ? styleSettings
            : root.section === "widgets" ? widgetSettings : placementSettings
    }

    Component {
        id: styleSettings
        ColumnLayout {
            spacing: Theme.spacing.md

            GridLayout {
                Layout.fillWidth: true
                columns: width >= 570 ? 4 : 2
                rowSpacing: 8
                columnSpacing: 8

                Repeater {
                    model: Appearance.presets
                    Button {
                        id: preset
                        required property var modelData
                        readonly property var values: modelData.settings
                        readonly property bool selected: Object.keys(values).every(key => root.settings[key] === values[key])
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: 86
                        text: Language.text(modelData.title)
                        hoverEnabled: true
                        onClicked: root.applyPreset(values)
                        contentItem: ColumnLayout {
                            spacing: 4
                            BarPreview {
                                Layout.fillWidth: true
                                miniature: true
                                settings: Object.assign({side: root.settings.side}, preset.values)
                            }
                            SettingText {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: preset.text
                                color: preset.selected ? Theme.onAccentContainer : Theme.textPrimary
                                elide: Text.ElideRight
                            }
                        }
                        background: Rectangle {
                            radius: Theme.radius.lg
                            color: preset.selected ? Theme.accentContainer
                                : preset.hovered ? Theme.surfaceElevated : Theme.surfaceVariant
                            border.width: preset.selected || preset.visualFocus ? 2 : Theme.borderWidth
                            border.color: preset.selected || preset.visualFocus ? Theme.primary : Theme.borderSubtle
                        }
                    }
                }
            }

            SettingText { text: Language.text("Оформление панели"); color: Theme.textPrimary }

            GridLayout {
                Layout.fillWidth: true
                columns: width >= 640 ? 2 : 1
                columnSpacing: Theme.spacing.lg
                rowSpacing: Theme.spacing.sm

                Repeater {
                    model: [
                        { key: "height", label: "Высота", min: 24, max: 72, fallback: 40 },
                        { key: "width", label: "Ширина панели, %", min: 55, max: 100, fallback: 100 },
                        { key: "margin", label: "Отступ панели", min: 0, max: 24, fallback: 0 },
                        { key: "radius", label: "Радиус углов", min: 0, max: 36, fallback: Theme.radius.lg }
                    ]
                    RowLayout {
                        id: option
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        required property var modelData
                        SettingText { Layout.fillWidth: true; text: Language.text(option.modelData.label) }
                        VisageSpinBox {
                            from: option.modelData.min
                            to: option.modelData.max
                            value: root.settings[option.modelData.key] ?? option.modelData.fallback
                            onValueModified: root.setOption(option.modelData.key, value)
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                SettingText {
                    Layout.fillWidth: true
                    text: Language.text("Непрозрачность панели") + " · " + Math.round(opacitySlider.value) + "%"
                }
                M3Slider {
                    id: opacitySlider
                    Layout.fillWidth: true
                    from: 75
                    to: 100
                    stepSize: 1
                    value: root.settings.opacity ?? 95
                    Accessible.name: Language.text("Непрозрачность панели")
                    onMoved: root.setOption("opacity", Math.round(value))
                }
            }

            RowLayout {
                Layout.fillWidth: true
                enabled: !root.settings.edgeFlow
                SettingText { Layout.fillWidth: true; text: Language.text("Форма панели") }
                VisageComboBox {
                    readonly property var shapes: ["islands", "flat", "rounded", "inner", "flare", "hug", "float"]
                    model: ["Отдельные секции", "Прямые углы", "Все углы скруглены", "Со стороны рабочего стола", "Плавные края", "Обтекание экрана (ii)", "Парящая (ii)"].map(label => Language.text(label))
                    currentIndex: Math.max(0, shapes.indexOf(root.settings.shape ?? "islands"))
                    onActivated: index => root.setOption("shape", shapes[index])
                }
            }

            RowLayout {
                Layout.fillWidth: true
                SettingText { Layout.fillWidth: true; text: Language.text("Стиль панели") }
                VisageComboBox {
                    readonly property var styles: ["pills", "solid", "clean"]
                    model: ["Капельки", "Сплошная", "Без капелек"].map(label => Language.text(label))
                    currentIndex: Math.max(0, styles.indexOf(Theme.barStyle))
                    onActivated: index => root.setOption("itemStyle", styles[index])
                }
            }

            VisageSwitch {
                text: Language.text("Изогнутая панель от края экрана")
                checked: root.settings.edgeFlow ?? false
                onToggled: root.setOption("edgeFlow", checked)
            }
            VisageSwitch {
                text: Language.text("Разделители между элементами")
                checked: root.settings.separators ?? false
                onToggled: root.setOption("separators", checked)
            }
        }
    }

    Component {
        id: widgetSettings
        ColumnLayout {
            spacing: Theme.spacing.md
            VisageSwitch {
                text: Language.text("Часы и дата отдельно")
                checked: Config.splitClock
                onToggled: root.setOption("splitClock", checked)
            }
            BarLayoutEditor { Layout.fillWidth: true }
        }
    }

    Component {
        id: placementSettings
        ColumnLayout {
            spacing: Theme.spacing.md

            SettingText { text: Language.text("Расположение панели"); color: Theme.textPrimary }
            RowLayout {
                Layout.fillWidth: true
                Repeater {
                    model: [{ side: "top", title: "Сверху" }, { side: "bottom", title: "Снизу" }]
                    SettingButton {
                        required property var modelData
                        Layout.fillWidth: true
                        text: Language.text(modelData.title)
                        selected: (root.settings.side ?? "top") === modelData.side
                        onClicked: root.setOption("side", modelData.side)
                    }
                }
            }
            VisageSwitch {
                text: Language.text("Автоскрытие панели")
                checked: root.settings.autoHide ?? false
                onToggled: root.setOption("autoHide", checked)
            }

            SettingText { text: Language.text("Мониторы"); color: Theme.textPrimary }
            Repeater {
                model: Quickshell.screens
                VisageSwitch {
                    required property var modelData
                    text: modelData.name
                    checked: !root.hiddenMonitors.includes(modelData.name)
                    onToggled: root.setOption("hiddenMonitors", checked
                        ? root.hiddenMonitors.filter(name => name !== modelData.name)
                        : [...root.hiddenMonitors, modelData.name])
                }
            }
        }
    }
}
