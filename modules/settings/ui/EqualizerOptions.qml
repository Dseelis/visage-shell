pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.core.config
import qs.core.services
import qs.core.theme

ColumnLayout {
    id: root
    spacing: Theme.spacing.md
    property var levels: EasyEffects.bands.slice()
    property string confirmation: ""
    readonly property var frequencies: ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]

    onVisibleChanged: if (visible) EasyEffects.check()
    Connections {
        target: EasyEffects
        function onBandsChanged() { root.levels = EasyEffects.bands.slice(); }
        function onApplied() {
            root.levels = EasyEffects.bands.slice();
            root.confirmation = Language.text("Профиль эквалайзера применён");
        }
    }

    RowLayout {
        Layout.fillWidth: true
        VisageSwitch {
            Layout.fillWidth: true
            text: Language.text("Обработка звука через EasyEffects")
            enabled: (EasyEffects.enabled || EasyEffects.available) && !EasyEffects.busy
            checked: EasyEffects.enabled
            onToggled: {
                root.confirmation = "";
                Config.appearance.set("audio.equalizerEnabled", checked);
            }
        }
        SettingButton {
            text: Language.text("Открыть EasyEffects")
            enabled: EasyEffects.enabled && EasyEffects.available && !EasyEffects.busy
            onClicked: EasyEffects.open()
        }
    }

    SettingText {
        Layout.fillWidth: true
        visible: !EasyEffects.available && !EasyEffects.busy && !EasyEffects.error
        text: Language.text("Flatpak EasyEffects не установлен")
    }
    SettingText {
        Layout.fillWidth: true
        visible: EasyEffects.enabled && EasyEffects.processing
        text: Language.text("EasyEffects запущен")
    }

    GridLayout {
        Layout.fillWidth: true
        columns: width >= 600 ? 2 : 1
        enabled: EasyEffects.enabled && EasyEffects.available && !EasyEffects.busy
        columnSpacing: Theme.spacing.lg

        Repeater {
            model: root.frequencies
            RowLayout {
                id: band
                required property string modelData
                required property int index
                Layout.fillWidth: true

                SettingText {
                    Layout.preferredWidth: 46
                    text: band.modelData + " " + Language.text("Гц")
                }
                Slider {
                    Layout.fillWidth: true
                    from: -12; to: 12; stepSize: 0.5
                    value: root.levels[band.index]
                    Accessible.name: band.modelData + " " + Language.text("Гц")
                    palette.highlight: Theme.primary
                    onMoved: {
                        const next = root.levels.slice();
                        next[band.index] = value;
                        root.levels = next;
                        root.confirmation = "";
                    }
                }
                SettingText {
                    Layout.preferredWidth: 46
                    text: (root.levels[band.index] > 0 ? "+" : "") + root.levels[band.index] + " " + Language.text("дБ")
                }
            }
        }
    }

    SettingText {
        Layout.fillWidth: true
        text: Language.text("Профиль Visage заменяет текущую цепочку эффектов вывода EasyEffects.")
    }

    RowLayout {
        SettingButton {
            text: Language.text("Сбросить")
            enabled: root.levels.some(level => level !== 0) && !EasyEffects.busy
            onClicked: {
                root.levels = root.frequencies.map(() => 0);
                root.confirmation = "";
            }
        }
        SettingButton {
            text: Language.text("Применить профиль эквалайзера")
            enabled: EasyEffects.enabled && EasyEffects.available && !EasyEffects.busy
            onClicked: EasyEffects.apply(root.levels)
        }
    }

    SettingText {
        Layout.fillWidth: true
        visible: !!text
        text: EasyEffects.error || root.confirmation
        color: EasyEffects.error ? Theme.error : Theme.textSecondary
    }
}
