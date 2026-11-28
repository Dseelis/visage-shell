import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.modules.screensaver
import "../ui"
import "../../screensaver/Art.js" as Art

// Экран ожидания: запуск по простою, эффект, палитра и собственный ASCII-арт.
// Все значения лежат в секции idle (idle.screensaver / idle.effect / idle.palette / idle.art).
ColumnLayout {
    id: root
    spacing: Theme.spacing.lg

    readonly property var effects: [
        { id: "random",     label: Language.text("Случайный") },
        { id: "decrypt",    label: Language.text("Расшифровка") },
        { id: "rain",       label: Language.text("Дождь") },
        { id: "beams",      label: Language.text("Лучи") },
        { id: "wave",       label: Language.text("Волна") },
        { id: "typewriter", label: Language.text("Печатная машинка") },
        { id: "hearts",     label: Language.text("Сердца") },
        { id: "glitch",     label: Language.text("Глитч") }
    ]
    readonly property var palettes: [
        { id: "accent",  label: Language.text("Акцент") },
        { id: "mono",    label: Language.text("Моно") },
        { id: "rainbow", label: Language.text("Радуга") }
    ]
    readonly property string currentEffect: Config.appearance.get("idle.effect", "random")
    readonly property string currentPalette: Config.appearance.get("idle.palette", "accent")

    function loadArt() {
        const stored = Config.appearance.get("idle.art", "");
        if (editor.text !== stored)
            editor.text = stored;
    }

    function commitArt() {
        const value = Art.sanitize(editor.text);
        if (value !== Config.appearance.get("idle.art", ""))
            Config.appearance.set("idle.art", value);
    }

    component Card: Rectangle {
        default property alias content: column.data
        Layout.fillWidth: true
        implicitHeight: column.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: column
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: Theme.spacing.lg
            }
            spacing: Theme.spacing.sm
        }
    }

    component CardTitle: Text {
        Layout.fillWidth: true
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize.md
        font.weight: Theme.fontWeight.medium
    }

    // ---- запуск по простою ----
    Card {
        RowLayout {
            Layout.fillWidth: true
            CardTitle { text: Language.text("Включать при простое") }
            VisageSpinBox {
                from: 0
                to: 180
                editable: true
                value: Config.appearance.get("idle.screensaver", 0)
                onValueModified: Config.appearance.set("idle.screensaver", value)
            }
        }
        SettingText {
            text: Language.text("Время в минутах. Ноль отключает автозапуск. Вручную экран ожидания включается из меню питания.")
        }
    }

    // ---- эффект ----
    Card {
        CardTitle { text: Language.text("Эффект анимации") }
        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm
            Repeater {
                model: root.effects
                SettingButton {
                    required property var modelData
                    text: modelData.label
                    selected: root.currentEffect === modelData.id
                    onClicked: Config.appearance.set("idle.effect", modelData.id)
                }
            }
        }

        CardTitle {
            Layout.topMargin: Theme.spacing.sm
            text: Language.text("Цвета")
        }
        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm
            Repeater {
                model: root.palettes
                SettingButton {
                    required property var modelData
                    text: modelData.label
                    selected: root.currentPalette === modelData.id
                    onClicked: Config.appearance.set("idle.palette", modelData.id)
                }
            }
        }
    }

    // ---- собственный ASCII-арт ----
    Card {
        CardTitle { text: Language.text("ASCII-арт") }
        SettingText {
            text: Language.text("Вставьте или нарисуйте свой арт. Пустое поле — арт по умолчанию. Лучше использовать моноширинный шрифт.")
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 200
            radius: Theme.radius.sm
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: editor.activeFocus ? Theme.borderFocus : Theme.borderSubtle
            clip: true

            ScrollView {
                anchors.fill: parent
                anchors.margins: 2

                TextArea {
                    id: editor
                    padding: Theme.spacing.sm
                    color: Theme.textPrimary
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.onPrimary
                    placeholderTextColor: Theme.textTertiary
                    placeholderText: Language.text("Свой ASCII-арт…")
                    font.family: Theme.fontMono
                    font.pixelSize: 13 * Theme.textScale
                    wrapMode: TextEdit.NoWrap
                    selectByMouse: true
                    persistentSelection: true
                    background: null

                    Component.onCompleted: root.loadArt()
                    onTextChanged: {
                        if (length > Art.limit)
                            remove(Art.limit, length);
                        saveTimer.restart();
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            SettingButton {
                text: Language.text("Вставить арт по умолчанию")
                onClicked: editor.text = Art.defaultArt
            }
            SettingButton {
                text: Language.text("Очистить арт")
                onClicked: editor.text = ""
            }
            Item { Layout.fillWidth: true }
            Text {
                text: editor.length + " / " + Art.limit
                color: editor.length >= Art.limit ? Theme.error : Theme.textTertiary
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSize.xs
            }
        }

        CardTitle {
            Layout.topMargin: Theme.spacing.sm
            text: Language.text("Предпросмотр")
        }
        Rectangle {
            id: stage
            Layout.fillWidth: true
            Layout.preferredHeight: 220
            radius: Theme.radius.md
            color: Theme.tintedSurface("#060608", 0.035)
            border.width: Theme.borderWidth
            border.color: Theme.borderSubtle
            clip: true

            AsciiArt {
                anchors.centerIn: parent
                text: Art.displayText(editor.text)
                maxWidth: Math.max(1, stage.width - 32)
                maxHeight: Math.max(1, stage.height - 32)
                effect: root.currentEffect
                palette: root.currentPalette
            }
        }
    }

    Timer {
        id: saveTimer
        interval: 500
        onTriggered: root.commitArt()
    }

    // Подхватываем сброс раздела и правки из других источников, пока поле не в фокусе.
    Connections {
        target: Config.appearance
        function onChanged(path) {
            if (!editor.activeFocus)
                root.loadArt();
        }
    }
}
