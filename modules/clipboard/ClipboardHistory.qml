import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell.Io
import qs.core.config
import qs.core.utils
import "../settings/ui"

ColumnLayout {
    id: root
    spacing: 8
    property var state: null
    property string error: ""
    property bool copying: false
    property bool refreshPending: false
    signal copied()

    function focusSearch() {
        search.forceActiveFocus();
    }

    function copy(entry) {
        if (!job.running) {
            copying = true;
            job.start(["clipboard", "copy", entry.id]);
        }
    }
    function description(item) {
        return item.mime.startsWith("image/") ? Language.text("Изображение") + " · " + item.preview
            + (item.width ? " · " + item.width + " × " + item.height : "") : item.preview;
    }
    function refresh() {
        if (!visible)
            return;
        if (job.running)
            refreshPending = true;
        else {
            refreshPending = false;
            job.start(["clipboard"]);
        }
    }
    Component.onCompleted: refresh()
    FileView {
        path: Config.dir + "/clipboard.json"
        watchChanges: true
        preload: false
        printErrors: false
        onFileChanged: root.refresh()
    }
    onVisibleChanged: refresh()
    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => {
            root.state = result;
            root.error = "";
            if (root.copying) {
                root.copying = false;
                root.copied();
            } else if (root.refreshPending) {
                Qt.callLater(root.refresh);
            }
        }
        onFailed: message => {
            root.copying = false;
            root.error = message;
            if (root.refreshPending)
                Qt.callLater(root.refresh);
        }
    }
    SettingText {
        text: root.error || (root.state?.available === false ? Language.text("Требуется wl-clipboard.")
            : Config.appearance.get("clipboard.privateMode", true) ? Language.text("Приватный режим")
            : root.state && !root.state.items.length ? Language.text("История пуста") : "")
        visible: !!text
    }
    RowLayout {
        Layout.fillWidth: true
        TextField { id: search; Layout.fillWidth: true; placeholderText: Language.text("Поиск") }
        SettingButton {
            text: Language.text("Очистить историю")
            enabled: !job.running && !!root.state?.items?.length
            onClicked: clearMenu.open()
            Menu {
                id: clearMenu
                MenuItem { text: Language.text("Подтвердить"); onTriggered: job.start(["clipboard", "clear"]) }
            }
        }
    }
    Repeater {
        model: (root.state?.items ?? []).filter(item => root.description(item).toLowerCase().includes(search.text.toLowerCase()))
        RowLayout {
            id: entry
            required property var modelData
            Layout.fillWidth: true
            Image {
                visible: !!entry.modelData.thumbnail
                source: entry.modelData.thumbnail ?? ""
                Layout.preferredWidth: 72
                Layout.preferredHeight: 48
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
            SettingText { text: root.description(entry.modelData); maximumLineCount: 2; elide: Text.ElideRight }
            SettingButton { text: Language.text("Копировать"); enabled: !job.running; onClicked: root.copy(entry.modelData) }
            SettingButton {
                text: entry.modelData.pinned ? "★" : "☆"
                Accessible.name: Language.text("Закрепить")
                onClicked: job.start(["clipboard", "pin", entry.modelData.id])
            }
            SettingButton { text: "×"; Accessible.name: Language.text("Удалить"); onClicked: job.start(["clipboard", "delete", entry.modelData.id]) }
        }
    }
}
