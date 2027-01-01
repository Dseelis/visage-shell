import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core.config
import qs.core.theme
import qs.core.services
import "../../ryoku/wallpaper/Transitions.js" as RyokuTransitions
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.lg

    property var foundWallpapers: []
    property string scannedDirectory: ""
    readonly property string currentPath: Config.appearance.get("wallpaper.path", "")
    readonly property string currentFit: Config.appearance.get("wallpaper.fit", "cover")

    readonly property string directory: Config.appearance.get("wallpaper.directory", "")

    function refreshWallpapers() {
        if (scanProc.running)
            return;
        scannedDirectory = directory;
        scanProc.running = true;
    }

    Component.onCompleted: refreshWallpapers()
    onDirectoryChanged: Qt.callLater(root.refreshWallpapers)

    Process {
        id: scanProc
        command: ["/usr/bin/python3", Quickshell.shellDir + "/tools/wallpaper-list.py", root.currentPath, root.scannedDirectory]
        stdout: StdioCollector { id: catalog }
        onExited: code => {
            if (root.scannedDirectory !== root.directory) {
                Qt.callLater(root.refreshWallpapers);
                return;
            }
            try {
                root.foundWallpapers = code === 0 ? JSON.parse(catalog.text).slice(0, 40) : [];
            } catch (error) {
                root.foundWallpapers = [];
            }
        }
    }

    signal openPage(string page)

    DesktopAppearancePreview {
        Layout.fillWidth: true
        sample: "wallpaper"
        wallpaper: root.currentPath
        fit: root.currentFit
    }

    SettingButton {
        text: Language.text("Папка обоев")
        onClicked: root.openPage("directories")
    }

    RowLayout {
        visible: Theme.visageStyle && !Ryogami.available
        SettingText { text: Language.text("Эффект смены обоев") }
        VisageComboBox {
            model: ["random"].concat(RyokuTransitions.names)
            currentIndex: model.indexOf(Config.appearance.get("wallpaper.ryokuTransition", "random"))
            onActivated: index => Config.appearance.set("wallpaper.ryokuTransition", model[index])
        }
    }

    // Путь к файлу обоев
    SettingsCard {
        Layout.fillWidth: true
        implicitHeight: pathCol.implicitHeight + Theme.spacing.lg * 2

        ColumnLayout {
            id: pathCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: Theme.spacing.lg
            }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Путь к изображению")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Theme.fontWeight.medium
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 38
                    radius: Theme.radius.sm
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: pathInput.activeFocus ? Theme.borderFocus : Theme.borderSubtle

                    TextInput {
                        id: pathInput
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.md
                        anchors.rightMargin: Theme.spacing.md
                        verticalAlignment: TextInput.AlignVCenter
                        text: root.currentPath
                        color: Theme.textPrimary
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize.sm
                        clip: true
                        onEditingFinished: Config.appearance.set("wallpaper.path", text.trim())

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: "/home/user/Pictures/wallpaper.jpg"
                            color: Theme.textTertiary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.sm
                            visible: pathInput.text.length === 0
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 90
                    implicitHeight: 38
                    radius: Theme.radius.full
                    color: applyMouse.containsMouse ? Theme.accentHover : Theme.accent

                    Text {
                        anchors.centerIn: parent
                        text: Language.text("Применить")
                        color: Theme.onAccent
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                        font.weight: Theme.fontWeight.medium
                    }
                    MouseArea {
                        id: applyMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Config.appearance.set("wallpaper.path", pathInput.text.trim())
                    }
                }

                Rectangle {
                    implicitWidth: 76
                    implicitHeight: 38
                    radius: Theme.radius.full
                    color: resetMouse.containsMouse ? Theme.interactiveHover : Theme.surface
                    border.width: Theme.borderWidth
                    border.color: Theme.borderSubtle

                    Text {
                        anchors.centerIn: parent
                        text: Language.text("Сброс")
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                    }
                    MouseArea {
                        id: resetMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            pathInput.text = "";
                            Config.appearance.set("wallpaper.path", "");
                        }
                    }
                }
            }

            // Режим заполнения
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Repeater {
                    model: [
                        { id: "cover",   label: Language.text("Заполнение") },
                        { id: "contain", label: Language.text("По размеру") },
                        { id: "fill",    label: Language.text("Растянуть") }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool active: root.currentFit === modelData.id

                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: Theme.radius.full
                        color: active ? Theme.accentContainer
                             : fitMouse.containsMouse ? Theme.interactiveHover : Theme.surface
                        border.width: Theme.borderWidth
                        border.color: active ? Theme.accent : Theme.borderSubtle

                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: active ? Theme.onAccentContainer : Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.sm
                        }
                        MouseArea {
                            id: fitMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Config.appearance.set("wallpaper.fit", modelData.id)
                        }
                    }
                }
            }
        }
    }

    // Найденные изображения
    Text {
        text: Language.text("Найденные обои (") + root.foundWallpapers.length + ")"
        color: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize.sm
        font.weight: Theme.fontWeight.medium
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 3
        columnSpacing: Theme.spacing.sm
        rowSpacing: Theme.spacing.sm
        visible: root.foundWallpapers.length > 0

        Repeater {
            model: root.foundWallpapers
            delegate: Rectangle {
                required property var modelData
                readonly property bool selected: root.currentPath === modelData.path

                Layout.fillWidth: true
                implicitHeight: 90
                radius: Theme.radius.md
                color: Theme.surfaceVariant
                border.width: selected ? 2 : 1
                border.color: selected ? Theme.accent : Theme.borderSubtle
                clip: true

                Image {
                    anchors.fill: parent
                    source: modelData.url
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 240
                    sourceSize.height: 160
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        pathInput.text = modelData.path;
                        Config.appearance.set("wallpaper.path", modelData.path);
                    }
                }
            }
        }
    }

    Text {
        visible: root.foundWallpapers.length === 0
        text: Language.text("В выбранной папке нет обоев")
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
        color: Theme.textTertiary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize.sm
    }
}
