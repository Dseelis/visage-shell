import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    // Card: Live preview
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: previewCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.accentContainer
        border.width: Theme.borderWidth
        border.color: Theme.accent

        ColumnLayout {
            id: previewCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.xs

            Text {
                text: Language.text("Живое превью")
                color: Theme.onAccentContainer
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.xl
                font.weight: Font.DemiBold
            }

            Text {
                Layout.fillWidth: true
                text: Theme.fontFamily + " · " + Math.round(Theme.textScale * 100) + "%  |  " + Theme.fontMono
                color: Theme.onAccentContainer
                opacity: 0.85
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSize.xs
                elide: Text.ElideRight
            }
        }
    }

    // Card: Font families
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: fontsCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: fontsCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.md

            Repeater {
                model: [
                    { name: Language.text("Шрифт интерфейса"), key: "typography.family", defaultValue: "Inter" },
                    { name: Language.text("Моноширинный шрифт"), key: "typography.mono", defaultValue: "JetBrains Mono" }
                ]

                RowLayout {
                    id: row
                    Layout.fillWidth: true
                    required property var modelData
                    spacing: Theme.spacing.sm

                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                        font.weight: Font.Medium
                    }

                    VisageTextField {
                        Layout.preferredWidth: 190
                        text: Config.appearance.get(row.modelData.key, row.modelData.defaultValue)
                        onEditingFinished: if (text.trim()) Config.appearance.set(row.modelData.key, text.trim())
                    }

                    SettingButton {
                        text: Language.text("Сброс")
                        onClicked: Config.appearance.reset(row.modelData.key)
                    }
                }
            }
        }
    }

    // Card: Scale, surfaces, radius & motion sliders
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: slidersCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: slidersCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.md

            Repeater {
                model: [
                    { name: Language.text("Масштаб текста"), key: "typography.scale", from: 0.75, to: 1.5, step: 0.05, fallback: 1 },
                    { name: Language.text("Непрозрачность поверхностей"), key: "visual.opacity", from: 0.75, to: 1, step: 0.05, fallback: 1 },
                    { name: Language.text("Толщина границ"), key: "visual.borderWidth", from: 0, to: 3, step: 1, fallback: 1 },
                    { name: Language.text("Скругление интерфейса"), key: "visual.radius", from: 0, to: 1.5, step: 0.1, fallback: 1 },
                    { name: Language.text("Интенсивность анимаций"), key: "motion.factor", from: 0, to: 2, step: 0.1, fallback: 1 }
                ]

                ColumnLayout {
                    id: sliderRow
                    Layout.fillWidth: true
                    required property var modelData
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacing.sm

                        Text {
                            Layout.fillWidth: true
                            text: sliderRow.modelData.name
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.sm
                            font.weight: Font.Medium
                        }

                        Text {
                            text: sliderRow.modelData.key === "visual.borderWidth"
                                ? slider.value + " px" : Math.round(slider.value * 100) + "%"
                            color: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.xs
                            font.weight: Font.Medium
                        }

                        SettingButton {
                            text: Language.text("Сброс")
                            onClicked: Config.appearance.reset(sliderRow.modelData.key)
                        }
                    }

                    Slider {
                        id: slider
                        Layout.fillWidth: true
                        from: sliderRow.modelData.from
                        to: sliderRow.modelData.to
                        stepSize: sliderRow.modelData.step
                        value: Config.appearance.get(sliderRow.modelData.key, sliderRow.modelData.fallback)
                        palette.highlight: Theme.accent
                        onMoved: Config.appearance.set(sliderRow.modelData.key, value)
                    }
                }
            }
        }
    }
}
