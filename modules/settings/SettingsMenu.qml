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
    readonly property bool searching: !!query.trim()
    readonly property var sectionPages: Registry.pages.filter(page => page.group === current?.group)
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

    ShellSurface {
        width: Math.min(1120, root.width > 32 ? root.width - 32 : 1120)
        height: Math.min(760, root.height > 32 ? root.height - 32 : 760)
        clip: true

        RowLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: 52
                radius: Theme.radius.lg
                color: Theme.surfaceVariant

                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 5
                    clip: true
                    contentWidth: availableWidth
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ScrollBar.vertical.policy: ScrollBar.AlwaysOff

                    ColumnLayout {
                        width: parent.width
                        spacing: 3

                        Repeater {
                            model: Registry.categories

                            SettingButton {
                                id: sectionButton
                                required property var modelData
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: 40
                                implicitHeight: 40
                                padding: 0
                                symbol: Registry.categoryIcons[modelData[0]]
                                iconSize: 19
                                selected: root.current?.group === modelData[0]
                                quiet: true
                                Accessible.name: Language.text(modelData[1])

                                contentItem: Item {
                                    ShellIcon {
                                        anchors.centerIn: parent
                                        name: sectionButton.symbol
                                        size: sectionButton.iconSize
                                        color: sectionButton.ink
                                    }
                                }

                                onClicked: {
                                    const section = modelData[0];
                                    if (root.current?.group === section) {
                                        root.query = "";
                                        return;
                                    }
                                    const recent = root.history.slice(0, root.historyIndex + 1).reverse()
                                        .map(id => Registry.pages.find(page => page.id === id))
                                        .find(page => page?.group === section);
                                    root.navigate((recent ?? Registry.pages.find(page => page.group === section)).id);
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.radius.lg
                color: "transparent"
                border.width: Theme.visageStyle ? 0 : Theme.borderWidth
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
                        VisageTextField {
                            id: search
                            Layout.fillWidth: true
                            implicitHeight: Math.max(36, contentHeight + 12)
                            leftPadding: 34
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.md
                            placeholderText: Language.text("Поиск настроек")
                            text: root.query
                            color: Theme.textPrimary
                            palette.placeholderText: Theme.textSecondary

                            ShellIcon {
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                name: "search"
                                size: 16
                                color: Theme.textSecondary
                            }
                            background: Rectangle {
                                radius: height / 2
                                color: Theme.background
                                border.width: search.activeFocus ? 2 : Theme.borderWidth
                                border.color: search.activeFocus ? Theme.focusRing : Theme.borderSubtle
                            }
                            onTextEdited: root.query = text
                            onAccepted: {
                                if (root.searching && root.matches.length)
                                    root.navigate(root.matches[0].id);
                            }
                            Keys.onEscapePressed: event => {
                                if (root.searching) {
                                    root.query = "";
                                    event.accepted = true;
                                }
                            }
                        }
                        SettingButton {
                            text: Language.text("Сброс")
                            visible: !root.searching && !!root.current.reset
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
                        text: Language.text(root.searching ? "Поиск настроек" : root.currentGroup)
                        font.family: Theme.headingFamily
                        font.pixelSize: Theme.fontSize.xxl * (Theme.visageStyle ? 1.65 : 1.3)
                        font.weight: Font.DemiBold
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                    }
                    Flow {
                        Layout.fillWidth: true
                        Layout.leftMargin: 20
                        Layout.rightMargin: 20
                        Layout.bottomMargin: 8
                        visible: !root.searching && root.sectionPages.length > 1
                        spacing: 5

                        Repeater {
                            model: root.sectionPages
                            SettingButton {
                                required property var modelData
                                symbol: Registry.pageIcons[modelData.id] ?? "settings"
                                iconSize: 14
                                text: Language.text(modelData.title)
                                selected: root.activePage === modelData.id
                                onClicked: root.navigate(modelData.id)
                            }
                        }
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

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.leftMargin: 20
                        Layout.rightMargin: 20
                        visible: root.searching
                        clip: true
                        spacing: 4
                        model: root.searching ? root.matches : []
                        ScrollBar.vertical: ScrollBar {}

                        header: SettingText {
                            visible: root.searching && !root.matches.length
                            height: visible ? implicitHeight : 0
                            text: Language.text("Ничего не найдено")
                        }

                        delegate: SettingButton {
                            required property var modelData
                            width: ListView.view.width
                            text: Language.text(modelData.title)
                            textAlignment: Text.AlignLeft
                            symbol: Registry.pageIcons[modelData.id] ?? "settings"
                            onClicked: root.navigate(modelData.id)
                        }
                    }

                    StackLayout {
                        visible: !root.searching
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
                                    if (["overview", "store", "audio"].includes(modelData.id))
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
