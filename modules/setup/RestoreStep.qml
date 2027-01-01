import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../settings/ui" as Ui

ColumnLayout {
    id: root
    spacing: Theme.spacing.md
    property var backups: []
    property string message: ""
    property bool failed: false
    property bool confirming: false
    property bool restoring: false
    readonly property bool setupBusy: job.running && restoring

    Component.onCompleted: job.start(["backup", "list"])

    DesktopSettingsJob {
        id: job
        onSucceeded: result => {
            root.backups = result.backups ?? [];
            root.failed = false;
            if (root.restoring)
                root.message = Language.text("Настройки восстановлены");
            root.restoring = false;
        }
        onFailed: error => { root.failed = true; root.message = error; root.restoring = false; }
    }
    Ui.VisageComboBox {
        id: backupChoice
        Layout.fillWidth: true
        visible: model.length > 0
        model: root.backups.map(entry => ({id: entry.id, label: Language.text(entry.label)}))
        textRole: "label"
        onActivated: root.confirming = false
    }
    Ui.SettingText {
        visible: !root.backups.length && !job.running && !root.failed
        text: Language.text("Резервных копий пока нет.")
    }
    Ui.SettingText {
        visible: root.confirming
        text: Language.text("Восстановление заменит текущие настройки Visage.")
    }
    Ui.SettingButton {
        visible: root.backups.length > 0
        enabled: !job.running && !Object.keys(Config.appearance.pending).length && !Object.keys(Config.appearance.inFlight).length && backupChoice.currentIndex >= 0
        filled: true
        text: Language.text(root.confirming ? "Подтвердить восстановление" : "Восстановить настройки")
        onClicked: {
            if (!root.confirming) {
                root.confirming = true;
                return;
            }
            root.confirming = false;
            root.restoring = true;
            job.start(["backup", "restore", root.backups[backupChoice.currentIndex].id]);
        }
    }
    Ui.SettingText { visible: !!root.message; text: root.message; color: root.failed ? Theme.error : Theme.onSurface }
}
