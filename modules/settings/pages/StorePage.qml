import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root

    signal openPage(string page)
    signal closeSettingsRequested()
    signal categoryRequested(string category)

    property string category: "fastfetch"
    property string filter: "all"
    property bool catalogLoaded: false
    readonly property bool showingSounds: category === "sounds"
    readonly property bool showingExtensions: category === "extensions"
    property var items: []
    property string action: "list"
    property string selection: ""
    property string message: ""
    property string output: ""
    property bool failed: false
    property bool cached: false
    property bool foreground: false
    property string activeSddm: ""
    property var failedImages: ({})
    property int shown: 12
    readonly property var filtered: {
        const query = search.text.trim().toLocaleLowerCase();
        const matches = items.filter(entry => entry.category === category
            && (!query || [entry.name, entry.description, entry.author, entry.source].filter(Boolean)
                .some(value => String(value).toLocaleLowerCase().includes(query))));
        const installed = matches.filter(entry => isInstalled(entry));
        const other = matches.filter(entry => !isInstalled(entry));
        if (filter === "installed")
            return installed;
        if (filter === "available")
            return other.filter(entry => !entry.paused);
        return installed.concat(other);
    }

    spacing: Theme.spacing.md

    function isInstalled(entry) {
        return entry.downloaded || (entry.category === "sddm" && entry.id === activeSddm);
    }

    function showCatalog() {
        if (!foreground || showingSounds || showingExtensions || task.running)
            return;
        if (!catalogLoaded)
            request("list", "");
        else if (category === "sddm" && !statusJob.running)
            statusJob.start(["visage-store", "sddm-status"]);
    }

    Component.onCompleted: Qt.callLater(showCatalog)
    onForegroundChanged: Qt.callLater(showCatalog)
    onCategoryChanged: {
        shown = 12;
        output = "";
        Qt.callLater(showCatalog);
    }
    onFilterChanged: shown = 12

    DesktopSettingsJob {
        id: statusJob
        script: "visage-store.py"
        onSucceeded: result => {
            root.activeSddm = result.activeSddm ?? "";
            if (root.action === "open-apply-terminal" && root.selection === root.activeSddm)
                root.message = Language.text("Тема выбрана для следующего запуска SDDM.");
        }
    }

    function request(operation, key) {
        if (task.running)
            return;
        action = operation;
        selection = key;
        failed = false;
        message = "";
        output = "";
        if (operation === "refresh")
            failedImages = ({});
        task.start(["visage-store", operation, key]);
    }

    function openFolder(entry) {
        const path = entry.category === "sddm" ? entry.path : entry.path.slice(0, entry.path.lastIndexOf("/"));
        root.closeSettingsRequested();
        Quickshell.execDetached(["xdg-open", path]);
    }

    DesktopSettingsJob {
        id: task
        script: "visage-store.py"

        onSucceeded: result => {
            if (result.items) {
                root.catalogLoaded = true;
                root.items = result.items;
                root.cached = result.cached ?? false;
            }
            if (result.activeSddm !== undefined)
                root.activeSddm = result.activeSddm;
            if (result.item) {
                root.items = root.items.map(entry => entry.id === result.item.id ? result.item : entry);
                root.message = Language.text("Тема скачана");
            }
            if (result.command) {
                if (root.action === "preview")
                    root.message = Language.text("Предпросмотр открыт. Нажмите «Применить», чтобы выбрать тему для входа.");
                else
                    root.message = Language.text("Подтвердите применение темы в терминале.");
                root.closeSettingsRequested();
                Quickshell.execDetached(result.command);
            }
            if (result.preview)
                root.output = result.preview;
            if (root.action === "apply")
                root.message = result.activeSddm === undefined ? Language.text("Тема Fastfetch применена")
                    : Language.text("Тема выбрана для следующего запуска SDDM.");
        }
        onFailed: message => {
            root.failed = true;
            root.message = message;
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Repeater {
            model: [
                {id: "fastfetch", title: "Fastfetch"},
                {id: "sddm", title: "SDDM"},
                {id: "sounds", title: Language.text("Звуки")},
                {id: "extensions", title: Language.text("Расширения")}
            ]
            SettingButton {
                required property var modelData
                Layout.fillWidth: true
                selected: root.category === modelData.id
                Accessible.checkable: true
                Accessible.checked: selected
                text: modelData.title
                onClicked: root.categoryRequested(modelData.id)
            }
        }
    }

    SettingText {
        visible: !root.showingSounds && !root.showingExtensions
        text: root.category === "sddm"
            ? Language.text("Скачайте тему, откройте предпросмотр или примените её для следующего запуска SDDM.")
            : Language.text("Скачайте пресет, посмотрите вывод Fastfetch и примените его к терминалу.")
    }

    Loader {
        Layout.fillWidth: true
        active: root.foreground && root.category === "fastfetch"
        visible: active
        sourceComponent: FastfetchLogoGallery {}
    }

    RowLayout {
        Layout.fillWidth: true
        visible: !root.showingSounds && !root.showingExtensions
        Repeater {
            model: [
                {id: "all", title: Language.text("Все")},
                {id: "installed", title: Language.text("Установленные")},
                {id: "available", title: Language.text("Доступные")}
            ]
            SettingButton {
                required property var modelData
                Layout.fillWidth: true
                selected: root.filter === modelData.id
                Accessible.checkable: true
                Accessible.checked: selected
                text: modelData.title
                onClicked: root.filter = modelData.id
            }
        }
    }

    SoundPacks { Layout.fillWidth: true; visible: root.showingSounds }

    RowLayout {
        Layout.fillWidth: true
        visible: !root.showingSounds

        VisageTextField {
            id: search
            Layout.fillWidth: true
            placeholderText: Language.text(root.showingExtensions ? "Поиск расширений" : "Поиск тем")
            Accessible.name: placeholderText
            onTextChanged: root.shown = 12
        }

        SettingButton {
            symbol: "updates"
            text: Language.text(root.showingExtensions ? "Обновить список" : "Обновить каталог")
            enabled: root.showingExtensions ? !!extensions.item && !extensions.item.loading : !task.running
            onClicked: {
                if (root.showingExtensions)
                    extensions.item?.refresh();
                else
                    root.request("refresh", "");
            }
        }
    }

    Loader {
        id: extensions
        Layout.fillWidth: true
        visible: root.showingExtensions
        active: visible && root.foreground
        sourceComponent: StoreExtensions { query: search.text }
    }

    SettingText {
        visible: !root.showingSounds && !root.showingExtensions && root.cached
        text: Language.text("Показан сохранённый каталог RyoStore.")
    }

    SettingText {
        visible: !root.showingSounds && !root.showingExtensions && root.catalogLoaded && !task.running && root.filtered.length === 0
        text: Language.text("Ничего не найдено")
    }

    GridLayout {
        id: gallery
        Layout.fillWidth: true
        visible: !root.showingSounds && !root.showingExtensions && root.filtered.length > 0
        columns: width >= 760 ? 3 : width >= 480 ? 2 : 1
        columnSpacing: Theme.spacing.md
        rowSpacing: Theme.spacing.md

        Repeater {
            model: root.filtered.slice(0, root.shown)

            Rectangle {
                id: card
                required property var modelData
                readonly property bool activeSddm: modelData.category === "sddm" && root.activeSddm === modelData.id
                readonly property bool chosen: root.selection === modelData.id && modelData.category === "sddm"

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: details.implicitHeight + 20
                radius: Theme.radius.lg
                color: Theme.surfaceVariant
                border.color: Theme.borderSubtle
                border.width: Theme.borderWidth

                ColumnLayout {
                    id: details
                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
                    spacing: Theme.spacing.sm

                    Rectangle {
                        id: cover
                        Layout.fillWidth: true
                        implicitHeight: 104
                        clip: true
                        radius: Theme.radius.md
                        color: Qt.darker(card.modelData.accent, 4)

                        Image {
                            id: artwork
                            anchors.fill: parent
                            source: card.modelData.image && !root.failedImages[card.modelData.image] ? card.modelData.image : ""
                            asynchronous: true
                            visible: status === Image.Ready
                            sourceSize.width: 480
                            fillMode: Image.PreserveAspectCrop
                            onStatusChanged: {
                                if (status === Image.Error && card.modelData.image) {
                                    const next = Object.assign({}, root.failedImages);
                                    next[card.modelData.image] = true;
                                    root.failedImages = next;
                                }
                            }
                        }
                        Column {
                            anchors.centerIn: parent
                            spacing: 6
                            visible: artwork.status !== Image.Ready

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: card.modelData.id === "amaterasu" ? "天照" : card.modelData.category === "sddm" ? "◉" : ">_"
                                font.family: card.modelData.id === "amaterasu" ? "Noto Sans CJK JP" : Theme.fontMono
                                font.pixelSize: 32
                                color: card.modelData.accent
                            }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 30
                                height: 1
                                color: card.modelData.accent
                            }
                        }
                    }

                    SettingText {
                        text: card.modelData.name
                        color: Theme.textPrimary
                        font.weight: Font.DemiBold
                        font.pixelSize: Theme.fontSize.lg
                    }
                    SettingText {
                        visible: root.isInstalled(card.modelData)
                        text: Language.text("Установлено")
                        color: Theme.success
                        font.pixelSize: Theme.fontSize.xs
                    }
                    SettingText {
                        Layout.minimumHeight: 40
                        text: Language.text(card.modelData.description)
                    }
                    SettingText {
                        visible: card.modelData.source !== undefined
                        text: card.modelData.source ?? ""
                        color: Theme.textTertiary
                        font.pixelSize: Theme.fontSize.xs
                    }

                    SettingButton {
                        Layout.fillWidth: true
                        visible: !card.modelData.downloaded
                        text: task.running && root.selection === card.modelData.id
                            ? Language.text("Скачивание…") : card.modelData.paused
                                ? Language.text("Загрузка приостановлена") : Language.text("Скачать")
                        filled: true
                        enabled: !task.running && !card.modelData.paused
                        onClicked: root.request("download", card.modelData.id)
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        visible: card.modelData.downloaded

                        SettingButton {
                            Layout.fillWidth: true
                            text: Language.text("Предпросмотр")
                            enabled: !task.running
                            onClicked: root.request("preview", card.modelData.id)
                        }
                        SettingButton {
                            Layout.fillWidth: true
                            text: card.activeSddm ? Language.text("Применена")
                                : card.chosen && task.running && root.action === "apply" ? Language.text("Применение…")
                                : Language.text("Применить")
                            filled: !card.activeSddm
                            enabled: !task.running && !card.activeSddm
                            onClicked: root.request("apply", card.modelData.id)
                        }
                    }
                    SettingText {
                        visible: card.chosen && !!root.message
                        text: root.message
                        color: root.failed ? Theme.error : Theme.textSecondary
                    }
                    SettingButton {
                        Layout.fillWidth: true
                        visible: card.chosen && !card.activeSddm && ((root.failed && root.action === "apply")
                            || root.action === "open-apply-terminal")
                        text: Language.text("Применить через терминал")
                        enabled: !task.running
                        onClicked: root.request("open-apply-terminal", card.modelData.id)
                    }
                    SettingButton {
                        visible: card.modelData.category === "sddm" && card.modelData.downloaded
                        text: Language.text("Папка")
                        enabled: !task.running
                        onClicked: root.openFolder(card.modelData)
                    }
                }
            }
        }
    }

    SettingButton {
        visible: !root.showingSounds && !root.showingExtensions && root.filtered.length > root.shown
        text: Language.text("Показать ещё")
        Layout.alignment: Qt.AlignHCenter
        onClicked: root.shown += 12
    }

    SettingText {
        visible: !root.showingSounds && !root.showingExtensions && ((root.message !== "" && !root.items.some(entry => entry.id === root.selection
                     && entry.category === "sddm")) || (["list", "refresh"].includes(root.action) && task.running))
        text: root.message || Language.text("Загрузка…")
        color: root.failed ? Theme.error : Theme.textSecondary
    }

    SettingButton {
        visible: !root.showingSounds && !root.showingExtensions && root.failed && root.action === "list"
        text: Language.text("Повторить")
        enabled: !task.running
        onClicked: root.request("list", "")
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: terminalPreview.implicitHeight + 24
        visible: !root.showingSounds && !root.showingExtensions && root.output !== ""
        radius: Theme.radius.md
        color: Theme.background
        border.color: Theme.border
        clip: true

        SettingText {
            id: terminalPreview
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
            text: root.output
            color: Theme.textPrimary
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSize.sm
        }
    }

    SettingButton {
        visible: root.category === "fastfetch"
        text: Language.text("Настройки Fastfetch")
        onClicked: root.openPage("fastfetch")
    }
}
