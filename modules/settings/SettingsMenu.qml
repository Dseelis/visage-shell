import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core.config
import qs.core.theme
import "SettingsRegistry.js" as Registry
import "ui"

OverlayWindow {
    id: root

    signal widgetEditorRequested()
    signal setupRequested()

    property string activePage: "overview"
    property string storeCategory: "fastfetch"
    property string audioSection: "main"
    property var history: ["overview"]
    property int historyIndex: 0
    property string query: ""
    readonly property var current: Registry.pages.find(page => page.id === activePage)
    readonly property string currentGroup: Registry.categories.find(group => group[0] === current?.group)?.[1] ?? ""
    readonly property bool storing: Object.keys(Config.appearance.pending).length > 0
        || Object.keys(Config.appearance.inFlight).length > 0
    readonly property var matches: {
        const terms = query.toLowerCase().trim().split(/\s+/).filter(Boolean);
        return Registry.pages.filter(page => {
            const text = [page.id, page.title, Language.text(page.title), page.words].join(" ").toLowerCase();
            return terms.every(term => text.includes(term));
        });
    }

    function navigate(id) {
        if (id === "audio-equalizer") {
            audioSection = "equalizer";
            id = "audio";
        } else if (id === "audio") {
            audioSection = "main";
        }
        if (id === "extensions") {
            storeCategory = "extensions";
            id = "store";
        }
        if (!Registry.pages.some(page => page.id === id))
            return false;
        query = "";
        if (activePage !== id) {
            history = history.slice(0, historyIndex + 1).concat(id);
            historyIndex = history.length - 1;
            activePage = id;
        }
        return true;
    }

    function historyStep(delta) {
        const target = historyIndex + delta;
        if (target >= 0 && target < history.length) {
            historyIndex = target;
            activePage = history[target];
            query = "";
        }
    }

    Shortcut {
        sequence: "Ctrl+F"
        enabled: root.open && !root.suppressFocus
        onActivated: { search.forceActiveFocus(); search.selectAll(); }
    }

    Rectangle {
        width: Math.min(1120, root.width > 32 ? root.width - 32 : 1120)
        height: Math.min(760, root.height > 32 ? root.height - 32 : 760)
        radius: Theme.amaterasu ? 8 : Theme.radius.lg
        color: Theme.background
        border.width: Theme.borderWidth
        border.color: Theme.borderStrong
        clip: true

        RowLayout {
            anchors.fill: parent
            anchors.margins: Theme.amaterasu ? 1 : 12
            spacing: Theme.amaterasu ? 0 : 12

            Rectangle {
                Layout.fillHeight: true
                implicitWidth: Math.min(228, parent.width * 0.31)
                radius: Theme.radius.md
                color: Theme.amaterasu ? Theme.background : Theme.surface

                Rectangle {
                    anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                    width: Theme.borderWidth
                    color: Theme.borderSubtle
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: Theme.spacing.sm
                    Text {
                        Layout.leftMargin: 4
                        text: Theme.amaterasu ? "Amaterasu" : Language.text("Настройки")
                        font.family: Theme.headingFamily
                        font.pixelSize: Theme.fontSize.xxl
                        font.weight: Font.DemiBold
                        color: Theme.textPrimary
                    }
                    VisageTextField {
                        id: search
                        Layout.fillWidth: true
                        implicitHeight: Math.max(37, contentHeight + 14)
                        leftPadding: 36
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.md
                        ShellIcon {
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            name: "search"
                            size: 18
                            color: Theme.textSecondary
                        }
                        text: root.query
                        placeholderText: Language.text("Поиск настроек")
                        color: Theme.textPrimary
                        palette.placeholderText: Theme.textSecondary
                        background: Rectangle {
                            radius: Theme.radius.sm
                            color: Theme.background
                            border.width: search.activeFocus ? 2 : Theme.borderWidth
                            border.color: search.activeFocus ? Theme.focusRing : Theme.border
                        }
                        onTextEdited: root.query = text
                        onAccepted: {
                            if (root.matches.length)
                                root.navigate(root.matches[0].id);
                        }
                    }
                    ScrollView {
                        clip: true
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: availableWidth
                        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                        ColumnLayout {
                            width: parent.width
                            spacing: 2
                            Repeater {
                                model: root.query.trim() ? [] : Registry.categories
                                ColumnLayout {
                                    id: category
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        Layout.fillWidth: true
                                        Layout.topMargin: 8
                                        Layout.leftMargin: 6
                                        text: Language.text(category.modelData[1])
                                        color: Theme.textSecondary
                                        font.family: Theme.fontMono
                                        font.pixelSize: Theme.fontSize.xs
                                        font.capitalization: Font.AllUppercase
                                        elide: Text.ElideRight
                                    }
                                    Repeater {
                                        model: Registry.pages.filter(page => page.group === category.modelData[0])
                                        SettingButton {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            quiet: true
                                            cornerRadius: Theme.radius.sm
                                            implicitHeight: 31
                                            textAlignment: Text.AlignLeft
                                            text: Language.text(modelData.title)
                                            selected: root.activePage === modelData.id
                                            onClicked: root.navigate(modelData.id)
                                        }
                                    }
                                }
                            }
                            Repeater {
                                model: root.query.trim() ? root.matches : []
                                SettingButton {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    textAlignment: Text.AlignLeft
                                    text: Language.text(modelData.title)
                                    onClicked: root.navigate(modelData.id)
                                }
                            }
                            Text {
                                Layout.margins: 8
                                visible: !!root.query.trim() && !root.matches.length
                                text: Language.text("Ничего не найдено")
                                color: Theme.textSecondary
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.amaterasu ? 0 : Theme.radius.lg
                color: Theme.surface
                border.width: Theme.amaterasu ? 0 : Theme.borderWidth
                border.color: Theme.borderSubtle
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.margins: 8
                        SettingButton {
                            symbol: "back"
                            Accessible.name: Language.text("Назад")
                            enabled: root.historyIndex > 0
                            onClicked: root.historyStep(-1)
                        }
                        SettingButton {
                            symbol: "forward"
                            Accessible.name: Language.text("Вперёд")
                            enabled: root.historyIndex < root.history.length - 1
                            onClicked: root.historyStep(1)
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.currentGroup === root.current.title ? "" : Language.text(root.currentGroup)
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.sm
                            color: Theme.textSecondary
                            elide: Text.ElideRight
                        }
                        SettingButton {
                            text: Language.text("Сброс")
                            visible: !!root.current.reset
                            Accessible.name: Language.text("Сбросить раздел")
                            onClicked: resetMenu.open()
                            Menu {
                                id: resetMenu
                                MenuItem {
                                    text: Language.text("Сбросить раздел")
                                    onTriggered: root.current.reset.forEach(key => Config.appearance.reset(key))
                                }
                            }
                        }
                        SettingButton {
                            symbol: "close"
                            Accessible.name: Language.text("Закрыть настройки (Esc)")
                            onClicked: root.closeRequested()
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 20
                        Layout.rightMargin: 20
                        Layout.bottomMargin: 4
                        text: Language.text(root.current.title)
                        font.family: Theme.headingFamily
                        font.pixelSize: Theme.fontSize.xxl * (Theme.amaterasu ? 1.65 : 1.3)
                        font.weight: Font.DemiBold
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 20
                        Layout.rightMargin: 20
                        visible: !!Config.appearance.errorMessage
                        Text {
                            Layout.fillWidth: true
                            text: Config.appearance.errorMessage
                            color: Theme.error
                            wrapMode: Text.Wrap
                        }
                        SettingButton { text: Language.text("Повторить"); onClicked: Config.appearance.save() }
                    }

                    StackLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        currentIndex: Registry.pages.findIndex(page => page.id === root.activePage)

                        Repeater {
                            model: Registry.pages
                            Flickable {
                                id: scroll
                                required property var modelData
                                contentWidth: width
                                contentHeight: page.implicitHeight + 36
                                clip: true
                                ScrollBar.vertical: ScrollBar {
                                    topPadding: 6
                                    bottomPadding: 6
                                    rightPadding: 6
                                }

                                Loader {
                                    id: page
                                    x: 20
                                    y: 8
                                    width: Math.max(0, scroll.width - 40)
                                }

                                Connections {
                                    target: page.item
                                    ignoreUnknownSignals: true
                                    function onSetupRequested() { root.setupRequested(); }
                                    function onOpenPage(id) { root.navigate(id); }
                                    function onWidgetEditorRequested() { root.widgetEditorRequested(); }
                                    function onCategoryRequested(category) { root.storeCategory = category; }
                                    function onAudioSectionRequested(section) { root.audioSection = section; }
                                    function onCloseSettingsRequested() { root.closeRequested(); }
                                }

                                function activate() {
                                    if (!root.open || root.activePage !== modelData.id || page.source.toString())
                                        return;
                                    const properties = Object.assign({}, modelData.properties || {});
                                    if (modelData.id === "overview" || modelData.id === "store")
                                        properties.foreground = Qt.binding(() => root.open && root.activePage === modelData.id);
                                    if (modelData.id === "store")
                                        properties.category = Qt.binding(() => root.storeCategory);
                                    if (modelData.id === "audio")
                                        properties.section = Qt.binding(() => root.audioSection);
                                    page.setSource("pages/" + modelData.file, properties);
                                }
                                Component.onCompleted: activate()
                                Connections {
                                    target: root
                                    function onOpenChanged() { scroll.activate(); }
                                    function onActivePageChanged() { scroll.activate(); }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Theme.borderSubtle
                    }
                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 20
                        Layout.bottomMargin: 8
                        text: Language.text(Config.appearance.errorMessage ? "Изменения не сохранены"
                            : root.storing ? "Сохранение…" : "Изменения сохранены")
                        color: Config.appearance.errorMessage ? Theme.error : Theme.textSecondary
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize.xs
                    }
                }
            }
        }
    }
}
