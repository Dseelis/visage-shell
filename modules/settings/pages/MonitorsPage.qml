import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property var outputs: []
    property double deadline: 0
    property int remaining: Math.max(0, Math.ceil((deadline - now) / 1000))
    property double now: Date.now()
    property string error: ""

    function request(...args) {
        error = "";
        job.start(["outputs"].concat(args));
    }

    Component.onCompleted: request("list")
    onVisibleChanged: if (visible && !job.running) request("list")

    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (root.visible && !job.running)
                root.request("list");
        }
    }

    Timer {
        interval: 250
        repeat: true
        running: root.deadline > 0 && root.visible
        onTriggered: {
            root.now = Date.now();
            if (root.remaining === 0 && !job.running)
                root.request("list");
        }
    }

    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => {
            root.now = Date.now();
            root.outputs = result.outputs;
            root.deadline = result.deadline;
        }
        onFailed: message => root.error = message
    }

    // Status / confirm bar
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        SettingText {
            text: root.deadline ? Language.text("Подтвердите изменение") + " · " + root.remaining + " s"
                : root.error || (job.running ? Language.text("Загрузка…") : "")
            color: root.deadline ? Theme.accent : root.error ? Theme.error : Theme.textSecondary
        }

        SettingButton {
            text: Language.text("Обновить")
            enabled: !job.running
            onClicked: root.request("list")
        }

        SettingButton {
            text: Language.text("Подтвердить")
            visible: root.deadline > 0
            enabled: !job.running
            filled: true
            onClicked: root.request("confirm")
        }

        SettingButton {
            text: Language.text("Отмена")
            visible: root.deadline > 0
            enabled: !job.running
            onClicked: root.request("revert")
        }
    }

    SettingText {
        visible: !!root.error && root.deadline > 0
        text: root.error
        color: Theme.error
    }

    MonitorLayout {
        id: layoutMap
        Layout.fillWidth: true
        outputs: root.outputs
        editable: !job.running && !root.deadline
        onPreviewRequested: positions => root.request("preview-layout", positions)
    }

    Repeater {
        model: root.outputs

        Rectangle {
            id: entry
            required property var modelData
            readonly property bool editable: !job.running && !root.deadline && !layoutMap.dirty
            readonly property bool enabledOutput: !!modelData.logical
            readonly property bool isPrimary: Config.appearance.get("monitors.primary", "") === modelData.name

            Layout.fillWidth: true
            implicitHeight: entryCol.implicitHeight + Theme.spacing.lg * 2
            radius: Theme.radius.lg
            color: Theme.surfaceVariant
            border.width: Theme.borderWidth
            border.color: entry.isPrimary ? Theme.accent : Theme.borderSubtle

            ColumnLayout {
                id: entryCol
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
                spacing: Theme.spacing.sm

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    Rectangle {
                        Layout.preferredWidth: 8
                        Layout.preferredHeight: 8
                        radius: 4
                        color: entry.enabledOutput ? Theme.success : Theme.textTertiary
                    }

                    Text {
                        Layout.fillWidth: true
                        text: [entry.modelData.name, entry.modelData.make, entry.modelData.model].filter(Boolean).join(" · ")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.md
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }

                VisageComboBox {
                    Layout.fillWidth: true
                    model: entry.modelData.modeLabels
                    currentIndex: entry.modelData.current_mode ?? -1
                    enabled: entry.editable && entry.enabledOutput
                    Accessible.name: Language.text("Разрешение и частота")
                    onActivated: index => root.request("preview", entry.modelData.name, "mode", model[index])
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    VisageComboBox {
                        Layout.fillWidth: true
                        model: ["1", "1.25", "1.5", "1.75", "2", "2.5", "3"]
                        currentIndex: model.indexOf(String(entry.modelData.logical?.scale ?? 1))
                        enabled: entry.editable && entry.enabledOutput
                        Accessible.name: Language.text("Масштаб")
                        onActivated: index => root.request("preview", entry.modelData.name, "scale", model[index])
                    }

                    VisageComboBox {
                        Layout.fillWidth: true
                        model: ["normal", "90", "180", "270", "flipped", "flipped-90", "flipped-180", "flipped-270"]
                        currentIndex: model.indexOf((entry.modelData.logical?.transform ?? "normal").toLowerCase().replace(/^_/, "").replace(/_/g, "-"))
                        enabled: entry.editable && entry.enabledOutput
                        Accessible.name: Language.text("Ориентация")
                        onActivated: index => root.request("preview", entry.modelData.name, "transform", model[index])
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    VisageSpinBox { id: xPos; from: -20000; to: 20000; editable: true; value: entry.modelData.logical?.x ?? 0; Accessible.name: "X" }
                    VisageSpinBox { id: yPos; from: -20000; to: 20000; editable: true; value: entry.modelData.logical?.y ?? 0; Accessible.name: "Y" }
                    SettingButton {
                        text: Language.text("Положение")
                        enabled: entry.editable && entry.enabledOutput
                        onClicked: root.request("preview", entry.modelData.name, "position", String(xPos.value), String(yPos.value))
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    SettingButton {
                        text: entry.enabledOutput ? Language.text("Отключить") : Language.text("Включить")
                        enabled: entry.editable
                        onClicked: root.request("preview", entry.modelData.name, entry.enabledOutput ? "off" : "on")
                    }

                    SettingButton {
                        text: Language.text("Основной для оболочки")
                        selected: entry.isPrimary
                        enabled: entry.enabledOutput
                        onClicked: Config.appearance.set("monitors.primary", selected ? "" : entry.modelData.name)
                    }
                }
            }
        }
    }
}
