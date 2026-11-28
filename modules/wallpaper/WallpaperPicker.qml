import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.core.compositor
import qs.core.config
import qs.core.theme

OverlayWindow {
    id: root
    dimBackground: false
    signal directoriesRequested()

    property string preferredOutput: ""
    property string outputName: ""
    screen: Quickshell.screens.find(s => s.name === root.outputName) ?? null
    readonly property var workspace: Compositor.workspaces.find(w => w.output === outputName && w.is_active)
    readonly property string currentPath: Config.wallpaperFor(outputName, workspace)
    readonly property string directory: Config.appearance.get("wallpaper.directory", "")
    property string target: "all"
    property string previewPath: ""
    property var images: []
    property bool loaded: false
    property bool failed: false
    readonly property var filtered: {
        const terms = search.text.toLowerCase().trim().split(/\s+/).filter(Boolean);
        return images.filter(item => terms.every(part => (item.name + " " + item.path).toLowerCase().includes(part)));
    }
    readonly property var highlighted: filtered[grid.currentIndex] ?? null
    readonly property string previewCandidate: Theme.amaterasu && Config.appearance.get("theme.amaterasu.wallpaperPreview", false)
        ? highlighted?.path ?? "" : ""
    readonly property string assignment: Config.wallpaperSelection(target, outputName, workspace)

    Component.onCompleted: {
        outputName = preferredOutput || Compositor.workspaces.find(w => w.is_focused)?.output
            || Config.appearance.get("monitors.primary", "") || Quickshell.screens[0]?.name || "";
        scan.running = true;
    }

    onPreviewCandidateChanged: {
        if (previewCandidate)
            previewTimer.restart();
        else {
            previewTimer.stop();
            previewPath = "";
        }
    }

    Timer { id: previewTimer; interval: 180; onTriggered: root.previewPath = root.previewCandidate }

    function apply() {
        if (highlighted) {
            Config.setWallpaper(target, highlighted.path, outputName, workspace);
            root.closeRequested();
        }
    }

    Process {
        id: scan
        command: ["/usr/bin/python3", Quickshell.shellDir + "/tools/wallpaper-list.py", root.currentPath, root.directory]
        stdout: StdioCollector { id: catalog }
        onExited: code => {
            root.loaded = true;
            if (code !== 0) {
                root.failed = true;
                return;
            }
            try {
                root.images = JSON.parse(catalog.text);
                const selected = root.images.findIndex(item => item.path === root.currentPath);
                grid.currentIndex = Math.max(0, selected);
                grid.positionViewAtIndex(grid.currentIndex, GridView.Contain);
            } catch (error) {
                root.failed = true;
            }
        }
    }

    Rectangle {
        id: dialog
        width: Math.min(1100, (root.screen?.width ?? 1160) - 40)
        height: Math.min(650, (root.screen?.height ?? 720) - 46)
        radius: Theme.radius.lg
        color: Theme.surface
        border.color: Theme.border
        border.width: Theme.borderWidth

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.md

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: Language.text("Обои")
                    color: Theme.textPrimary
                    font.family: Theme.headingFamily
                    font.pixelSize: Theme.fontSize.xxl * 1.15
                }
                TonalButton {
                    text: Language.text("Каталоги")
                    quiet: true
                    onClicked: root.directoriesRequested()
                }
                TonalButton {
                    symbol: "close"; quiet: true
                    Accessible.name: Language.text("Закрыть")
                    onClicked: root.closeRequested()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Theme.spacing.lg

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumWidth: 150
                    Layout.preferredWidth: Math.round(dialog.width * 0.54)
                    spacing: Theme.spacing.sm

                    TextField {
                        id: search
                        Layout.fillWidth: true
                        placeholderText: Language.text("Поиск обоев")
                        selectByMouse: true
                        onTextEdited: {
                            grid.currentIndex = root.filtered.length ? 0 : -1;
                            grid.positionViewAtBeginning();
                        }
                        Keys.onDownPressed: grid.forceActiveFocus()
                        onAccepted: if (root.highlighted) grid.forceActiveFocus()
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        GridView {
                            id: grid
                            anchors.fill: parent
                            readonly property int columns: Math.max(1, Math.floor(width / 145))
                            cellWidth: width / columns
                            cellHeight: Math.round(cellWidth * 0.67)
                            clip: true
                            focus: true
                            activeFocusOnTab: true
                            model: root.filtered
                            ScrollBar.vertical: ScrollBar {}
                            Keys.onReturnPressed: root.apply()
                            Keys.onEnterPressed: root.apply()

                            delegate: Item {
                                id: tile
                                required property var modelData
                                required property int index
                                width: grid.cellWidth
                                height: grid.cellHeight
                                Accessible.name: modelData.name

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 4
                                    color: Theme.surfaceVariant
                                    border.width: tile.index === grid.currentIndex ? 2 : Theme.borderWidth
                                    border.color: tile.index === grid.currentIndex ? Theme.primary : Theme.borderSubtle

                                    Image {
                                        anchors.fill: parent
                                        anchors.margins: 3
                                        source: tile.modelData.url
                                        sourceSize.width: 260
                                        sourceSize.height: 180
                                        asynchronous: true
                                        fillMode: Image.PreserveAspectCrop
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        grid.currentIndex = tile.index;
                                        grid.forceActiveFocus();
                                    }
                                    onDoubleClicked: {
                                        grid.currentIndex = tile.index;
                                        root.apply();
                                    }
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            width: parent.width - 12
                            visible: !grid.count
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: Language.text(root.failed ? "Не удалось прочитать обои"
                                : !root.loaded ? "Загрузка…" : search.text ? "Ничего не найдено" : "В выбранной папке нет обоев")
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                        }
                    }
                }

                ColumnLayout {
                    Layout.preferredWidth: Math.round(dialog.width * 0.40)
                    Layout.minimumWidth: 135
                    Layout.fillHeight: true
                    spacing: Theme.spacing.sm

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        color: Theme.background
                        radius: Theme.radius.sm
                        border.color: Theme.borderSubtle

                        Image {
                            anchors.fill: parent
                            anchors.margins: 1
                            source: root.highlighted?.url ?? ""
                            sourceSize.width: 900
                            sourceSize.height: 640
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.highlighted?.name ?? ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.md
                    }
                    ComboBox {
                        id: targetPicker
                        Layout.fillWidth: true
                        model: [
                            {key: "all", label: Language.text("Общие обои")},
                            ...(root.outputName ? [{key: "output", label: Language.text("Этот монитор")}] : []),
                            ...(root.workspace ? [{key: "workspace", label: Language.text("Этот рабочий стол")}] : [])
                        ]
                        textRole: "label"
                        currentIndex: Math.max(0, model.findIndex(item => item.key === root.target))
                        onActivated: index => root.target = model[index].key
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        TonalButton {
                            Layout.fillWidth: true
                            quiet: true
                            visible: root.target !== "all" && !!root.assignment
                            text: Language.text("Сбросить")
                            onClicked: Config.setWallpaper(root.target, "", root.outputName, root.workspace)
                        }
                        TonalButton {
                            Layout.fillWidth: true
                            filled: true
                            text: Language.text("Применить")
                            enabled: !!root.highlighted
                            onClicked: root.apply()
                        }
                    }
                }
            }
        }
    }
}
