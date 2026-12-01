import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../ui"
import qs.core.config
import qs.core.theme

ColumnLayout {
    id: root
    spacing: Theme.spacing.lg
    property bool applicationThemesOpen: false

    readonly property var accentPresets: [
        { name: "Google Blue", hex: "#4285F4" },
        { name: "Indigo",      hex: "#5E81F4" },
        { name: "Teal",        hex: "#2DD4BF" },
        { name: "Green",       hex: "#34A853" },
        { name: "Amber",       hex: "#FBBC04" },
        { name: "Coral",       hex: "#EA4335" },
        { name: "Violet",      hex: "#A78BFA" }
    ]

    AmaterasuOptions { Layout.fillWidth: true }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: languageControls.implicitHeight + 32
        radius: Theme.radius.lg
        color: Theme.surfaceVariant

        ColumnLayout {
            id: languageControls
            anchors.fill: parent
            anchors.margins: 16

            Text {
                text: Language.text("Язык интерфейса")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Theme.fontWeight.medium
            }

            RowLayout {
                Layout.fillWidth: true
                Repeater {
                    model: [
                        { code: "ru", label: "Русский" },
                        { code: "en", label: "English" },
                        { code: "uk", label: "Українська" }
                    ]
                    SettingButton {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.label
                        selected: Language.code === modelData.code
                        onClicked: Language.select(modelData.code)
                    }
                }
            }
        }
    }

    // Тема оформления
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: themeCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: themeCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: Theme.spacing.lg
            }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Тема оформления")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Theme.fontWeight.medium
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Repeater {
                    model: [
                        { id: "dark",   label: Language.text("Тёмная") },
                        { id: "light", label: Language.text("Светлая") },
                        { id: "auto", label: Language.text("По времени") }
                    ]
                    delegate: Button {
                        id: choice
                        required property var modelData
                        readonly property bool chosen: Theme.mode === modelData.id
                        readonly property var sample: modelData.id === "dark" ? Theme._dark
                            : Theme._light
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: 92
                        padding: 8
                        text: modelData.label
                        Accessible.checkable: true
                        Accessible.checked: chosen
                        onClicked: Theme.setMode(modelData.id)
                        background: Rectangle {
                            color: choice.chosen ? Theme.accentContainer : Theme.surface
                            radius: Theme.radius.md
                            border.width: choice.visualFocus || choice.chosen ? 2 : 0
                            border.color: Theme.focusRing
                        }
                        contentItem: ColumnLayout {
                            spacing: 4
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: Theme.radius.sm
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: Theme.tintedSurface(choice.sample.background, 0.08) }
                                    GradientStop { position: 1; color: Theme.tintedSurface(choice.modelData.id === "auto" ? Theme._dark.surfaceElevated : choice.sample.surfaceElevated, 0.24) }
                                }
                                Row {
                                    anchors { left: parent.left; top: parent.top; margins: 6 }
                                    spacing: 3
                                    Rectangle { width: 18; height: 4; radius: 2; color: Theme.accent }
                                    Rectangle { width: 6; height: 4; radius: 2; color: choice.sample.textTertiary }
                                }
                                Rectangle {
                                    anchors { right: parent.right; bottom: parent.bottom; margins: 6 }
                                    width: parent.width * 0.46
                                    height: parent.height * 0.55
                                    radius: 4
                                    color: Theme.tintedSurface(choice.sample.surface, 0.12)
                                    Rectangle {
                                        anchors { left: parent.left; top: parent.top; margins: 4 }
                                        width: parent.width * 0.5; height: 3; radius: 2
                                        color: choice.sample.textSecondary
                                    }
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: choice.text
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.md
                                font.weight: Font.Medium
                                color: choice.chosen ? Theme.onAccentContainer : Theme.textPrimary
                            }
                        }
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                text: SystemTheme.error || SystemTheme.accentError
                    || Language.text("Светлый и тёмный режим передаются совместимым приложениям.")
                color: SystemTheme.error || SystemTheme.accentError ? Theme.error : Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: 13
                wrapMode: Text.Wrap
            }
        }
    }

    // Акцентный цвет
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: accCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: accCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: Theme.spacing.lg
            }
            spacing: Theme.spacing.md

            Text {
                text: Language.text("Акцентный цвет")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Theme.fontWeight.medium
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Repeater {
                    model: [
                        { id: "default", label: Language.text("Киноварь") },
                        { id: "manual",  label: Language.text("Свой цвет") },
                        { id: "wallpaper", label: Language.text("Из обоев") }
                    ]
                    delegate: SettingButton {
                        required property var modelData
                        Layout.fillWidth: true
                        selected: Theme.accentMode === modelData.id
                        text: modelData.label
                        onClicked: Theme.setAccentMode(modelData.id)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm
                visible: Theme.accentMode === "manual"

                Repeater {
                    model: root.accentPresets
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool selected: String(Theme.manualAccent).toLowerCase() === modelData.hex.toLowerCase()

                        implicitWidth: 28
                        implicitHeight: 28
                        radius: Theme.radius.full
                        color: modelData.hex
                        border.width: selected ? 2 : 1
                        border.color: selected ? Theme.textPrimary : Theme.border

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Theme.setAccent(modelData.hex);
                                hexInput.text = modelData.hex;
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: 100
                    implicitHeight: 32
                    radius: Theme.radius.sm
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: hexInput.activeFocus ? Theme.borderFocus : Theme.borderSubtle

                    TextInput {
                        id: hexInput
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.sm
                        anchors.rightMargin: Theme.spacing.sm
                        verticalAlignment: TextInput.AlignVCenter
                        text: String(Theme.manualAccent).toUpperCase()
                        color: Theme.textPrimary
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize.sm
                        maximumLength: 7
                        onEditingFinished: {
                            if (/^#[0-9a-fA-F]{6}$/.test(text))
                                Theme.setAccent(text);
                        }
                    }
                }
            }
        }
    }

    SettingButton {
        Layout.fillWidth: true
        selected: root.applicationThemesOpen
        text: Language.text("Цвета приложений")
        onClicked: root.applicationThemesOpen = !root.applicationThemesOpen
    }
    ColumnLayout {
        Layout.fillWidth: true
        visible: root.applicationThemesOpen
        Repeater {
            model: [
                { key: "kitty", label: "Kitty" },
                { key: "prism", label: "Prism Launcher" },
                { key: "gtk", label: "GTK / Libadwaita" },
                { key: "qt", label: "Qt 6" }
            ]
            VisageSwitch {
                required property var modelData
                readonly property string path: "theme.applications." + modelData.key
                text: modelData.label
                checked: Config.appearance.get(path, ["kitty", "qt"].includes(modelData.key))
                onToggled: Config.appearance.set(path, checked)
            }
        }
        SettingText {
            text: Language.text("Перезапустите приложения, чтобы применить палитру.")
        }
        SettingText {
            visible: Config.appearance.get("theme.applications.qt", true) && SystemTheme.qtPlatformAvailable === false
            text: Language.text("Для общей палитры Qt 6 установите qt6ct. qBittorrent может использовать палитру Visage напрямую.")
        }
        SettingText {
            visible: Config.appearance.get("theme.applications.qt", true) && SystemTheme.qtPlatformAvailable === true
            text: Language.text("После первого включения палитры Qt 6 войдите в сеанс Niri заново.")
        }
        SettingText {
            Layout.fillWidth: true
            visible: !!SystemTheme.applicationsError
            text: SystemTheme.applicationsError
            color: Theme.error
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: motionOptions.implicitHeight + 2 * Theme.spacing.lg
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: motionOptions
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.lg }
            spacing: Theme.spacing.sm

            SettingText {
                text: Language.text("Анимации оболочки")
                color: Theme.textPrimary
                font.weight: Font.DemiBold
            }

            RowLayout {
                Layout.fillWidth: true

                Repeater {
                    model: [
                        { id: "all", label: Language.text("Все") },
                        { id: "half", label: Language.text("Половина") },
                        { id: "none", label: Language.text("Нет") }
                    ]
                    SettingButton {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.label
                        selected: Theme.motionLevel === modelData.id
                        onClicked: Config.appearance.set("motion.level", modelData.id)
                    }
                }
            }

            SettingText {
                text: Theme.motionLevel === "none" ? Language.text("Интерфейс меняется мгновенно.")
                    : Theme.motionLevel === "half" ? Language.text("Только короткие переходы и изменение показателей.")
                    : Language.text("Плавное появление окон, меню и уведомлений, а также эффекты наведения.")
            }
        }
    }
}
