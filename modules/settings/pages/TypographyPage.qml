import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import "../ui"

ColumnLayout {
    spacing: 12
    Repeater {
        model: [
            {name: Language.text("Шрифт интерфейса"), key: "typography.family", defaultValue: "Inter"},
            {name: Language.text("Моноширинный шрифт"), key: "typography.mono", defaultValue: "JetBrains Mono"}
        ]
        RowLayout {
            id: row
            Layout.fillWidth: true
            required property var modelData
            SettingText { text: row.modelData.name }
            VisageTextField {
                Layout.preferredWidth: 180
                text: Config.appearance.get(row.modelData.key, row.modelData.defaultValue)
                onEditingFinished: if (text.trim()) Config.appearance.set(row.modelData.key, text.trim())
            }
            SettingButton { text: Language.text("Сброс"); onClicked: Config.appearance.reset(row.modelData.key) }
        }
    }
    Repeater {
        model: [
            {name: Language.text("Масштаб текста"), key: "typography.scale", from: 0.75, to: 1.5, step: 0.05, fallback: 1},
            {name: Language.text("Непрозрачность поверхностей"), key: "visual.opacity", from: 0.75, to: 1, step: 0.05, fallback: 1},
            {name: Language.text("Толщина границ"), key: "visual.borderWidth", from: 0, to: 3, step: 1, fallback: 1},
            {name: Language.text("Скругление интерфейса"), key: "visual.radius", from: 0, to: 1.5, step: 0.1, fallback: 1},
            {name: Language.text("Интенсивность анимаций"), key: "motion.factor", from: 0, to: 2, step: 0.1, fallback: 1}
        ]
        RowLayout {
            id: row
            Layout.fillWidth: true
            required property var modelData
            SettingText { text: row.modelData.name + " · " + (row.modelData.key === "visual.borderWidth" ? slider.value + " px" : Math.round(slider.value * 100) + "%") }
            Slider {
                id: slider
                Layout.preferredWidth: 155
                from: row.modelData.from
                to: row.modelData.to
                stepSize: row.modelData.step
                value: Config.appearance.get(row.modelData.key, row.modelData.fallback)
                onMoved: Config.appearance.set(row.modelData.key, value)
            }
            SettingButton { text: Language.text("Сброс"); onClicked: Config.appearance.reset(row.modelData.key) }
        }
    }
    SettingText { text: Language.text("Живое превью"); font.pixelSize: Theme.fontSize.xl; color: Theme.textPrimary }
}
