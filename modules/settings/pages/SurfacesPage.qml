import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.components
import qs.core.config
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    DesktopAppearancePreview {
        Layout.fillWidth: true
    }

    GridLayout {
        Layout.fillWidth: true
        columns: width >= 490 ? 4 : 2
        rowSpacing: 8
        columnSpacing: 8
        Repeater {
            model: [
                { title: "Плотная", opacity: 1 },
                { title: "Лёгкое стекло", opacity: 0.95 },
                { title: "Мягкое стекло", opacity: 0.88 },
                { title: "Прозрачная", opacity: 0.78 }
            ]
            Button {
                id: preset
                required property var modelData
                readonly property bool selected: Math.abs(Theme.surfaceOpacity - modelData.opacity) < 0.005
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 82
                text: Language.text(modelData.title)
                onClicked: Config.appearance.set("visual.opacity", modelData.opacity)
                contentItem: ColumnLayout {
                    spacing: 5
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 43
                        implicitHeight: 23
                        radius: 6
                        color: Theme.accent
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 3
                            radius: 4
                            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, preset.modelData.opacity)
                        }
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
                    color: preset.selected ? Theme.accentContainer : preset.hovered ? Theme.surfaceElevated : Theme.surfaceVariant
                    border.width: preset.visualFocus || preset.selected ? 2 : Theme.borderWidth
                    border.color: preset.visualFocus || preset.selected ? Theme.primary : Theme.borderSubtle
                }
            }
        }
    }

    VisageSwitch {
        text: Language.text("Размытие фона виджетов")
        checked: Theme.backdropBlur
        onToggled: Config.appearance.set("visual.blur", checked)
    }

    RowLayout {
        Layout.fillWidth: true
        SettingText {
            Layout.fillWidth: true
            text: Language.text("Непрозрачность поверхностей") + " · " + Math.round(opacitySlider.value) + "%"
        }
        M3Slider {
            id: opacitySlider
            Layout.fillWidth: true
            from: 0.75
            to: 1
            stepSize: 0.01
            value: Theme.surfaceOpacity
            Accessible.name: Language.text("Непрозрачность поверхностей")
            onMoved: Config.appearance.set("visual.opacity", Math.round(value * 100) / 100)
        }
    }
}
