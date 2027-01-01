pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell
import qs.core.config
import qs.core.theme
import qs.core.utils

ColumnLayout {
    id: root
    property string active: ""
    property string source: ""
    property string message: ""
    property bool failed: false
    property bool applying: false
    spacing: Theme.spacing.sm

    function load() {
        if (!job.running)
            job.start(["fastfetch", "logo-status"]);
    }

    function apply(action, value) {
        if (job.running)
            return;
        failed = false;
        message = "";
        applying = true;
        job.start(["fastfetch", action, value]);
    }

    Component.onCompleted: load()

    DesktopSettingsJob {
        id: job
        script: "fastfetch-settings.py"
        onSucceeded: result => {
            root.active = result.active;
            root.source = result.source;
            if (root.applying)
                root.message = Language.text("Картинка Fastfetch применена");
            root.applying = false;
        }
        onFailed: message => {
            root.applying = false;
            root.failed = true;
            root.message = message;
        }
    }

    FileDialog {
        id: filePicker
        title: Language.text("Выбрать картинку Fastfetch")
        options: FileDialog.DontUseNativeDialog
        acceptLabel: Language.text("Открыть")
        rejectLabel: Language.text("Отмена")
        nameFilters: [Language.text("Изображения") + " (*.png *.jpg *.jpeg *.webp *.gif *.bmp)"]
        onAccepted: {
            const path = String(selectedFile);
            if (path.startsWith("file:///"))
                root.apply("logo-file", decodeURIComponent(path.slice(7)));
        }
    }

    RowLayout {
        Layout.fillWidth: true
        SettingText {
            Layout.fillWidth: true
            text: Language.text("Картинки Fastfetch")
            color: Theme.textPrimary
        }
        SettingButton {
            text: Language.text("Выбрать свою картинку")
            enabled: !job.running
            onClicked: filePicker.open()
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: width < 520 ? 2 : 4
        uniformCellWidths: true

        Repeater {
            model: [
                { id: "cover", file: "cover.png", label: Language.text("Обложка") },
                { id: "banana", file: "banana.jpeg", label: Language.text("Банан") },
                { id: "needy-girl", file: "needy-girl.webp", label: "Needy Girl Overdose" },
                { id: "photo", file: "photo.jpg", label: Language.text("Фото") }
            ]
            ColumnLayout {
                id: tile
                required property var modelData
                readonly property bool selected: root.active === modelData.id
                Layout.fillWidth: true

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 100
                    color: Theme.background
                    radius: Theme.radius.md
                    border.color: tile.selected ? Theme.primary : Theme.border
                    border.width: tile.selected ? 2 : 1
                    Image {
                        anchors.fill: parent
                        anchors.margins: 4
                        source: Qt.resolvedUrl("../../../assets/fastfetch/" + tile.modelData.file)
                        fillMode: Image.PreserveAspectFit
                        sourceSize: Qt.size(300, 200)
                        asynchronous: true
                        Accessible.name: tile.modelData.label
                    }
                    HoverHandler { enabled: !job.running && !tile.selected; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        enabled: !job.running && !tile.selected
                        onTapped: root.apply("logo-preset", tile.modelData.id)
                    }
                }
                SettingButton {
                    Layout.fillWidth: true
                    text: tile.modelData.label
                    selected: tile.selected
                    enabled: !job.running && !tile.selected
                    Accessible.description: Language.text("Применить")
                    onClicked: root.apply("logo-preset", tile.modelData.id)
                }
            }
        }
    }

    SettingText {
        visible: !!root.message || root.active === "custom"
        text: root.message || Language.text("Используется своя картинка")
        color: root.failed ? Theme.error : Theme.textSecondary
    }
    Image {
        Layout.preferredWidth: 140
        Layout.preferredHeight: 96
        visible: root.active === "custom" && !!root.source
        source: visible ? "file://" + root.source.split("/").map(encodeURIComponent).join("/") : ""
        fillMode: Image.PreserveAspectFit
        asynchronous: true
    }
}
