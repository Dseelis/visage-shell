import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.core.config
import qs.core.services
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md
    property var system: null
    property string error: ""
    property bool foreground: false
    property var wallpapers: []
    readonly property string profileName: Config.appearance.get("theme.visage.name", "") || system?.hostname || "Visage Shell"
    readonly property string wallpaper: Config.appearance.get("wallpaper.path", "")
    readonly property string directory: Config.appearance.get("wallpaper.directory", "")
    readonly property string heroPath: Config.appearance.get("theme.visage.hero", "") || wallpaper
    signal openPage(string page)

    function fileUrl(path) {
        const absolute = path.startsWith("~/") ? Quickshell.env("HOME") + path.slice(1) : path;
        return "file://" + absolute.split("/").map(encodeURIComponent).join("/");
    }

    function refreshWallpapers() {
        if (!root.foreground || wallpaperScan.running)
            return;
        wallpaperScan.directory = root.directory;
        wallpaperScan.current = root.wallpaper;
        wallpaperScan.running = true;
    }

    onForegroundChanged: Qt.callLater(refreshWallpapers)
    onDirectoryChanged: Qt.callLater(refreshWallpapers)
    onWallpaperChanged: Qt.callLater(refreshWallpapers)
    Component.onCompleted: {
        job.start(["system"]);
        Qt.callLater(refreshWallpapers);
    }

    DesktopSettingsJob {
        id: job
        onSucceeded: result => root.system = result
        onFailed: message => root.error = message
    }

    Process {
        id: wallpaperScan
        property string directory: ""
        property string current: ""
        command: ["/usr/bin/python3", Quickshell.shellPath("tools/wallpaper-list.py"), current, directory]
        stdout: StdioCollector { id: catalog }
        onExited: code => {
            if (directory !== root.directory || current !== root.wallpaper) {
                Qt.callLater(root.refreshWallpapers);
                return;
            }
            try {
                const items = code === 0 ? JSON.parse(catalog.text) : [];
                const selected = items.find(item => item.path === current);
                root.wallpapers = (selected ? [selected, ...items.filter(item => item !== selected)] : items).slice(0, 4);
            } catch (error) {
                root.wallpapers = [];
            }
        }
    }

    SettingText {
        Layout.fillWidth: true
        text: root.profileName
        color: Theme.textPrimary
        font.family: Theme.headingFamily
        font.pixelSize: Theme.fontSize.xxl * 1.4
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }

    SettingsCard {
        Layout.fillWidth: true
        implicitHeight: hero.implicitHeight + 24
        radius: Math.round(23 * Theme.radiusScale)

        GridLayout {
            id: hero
            anchors.fill: parent
            anchors.margins: 12
            columns: root.width >= 490 ? 2 : 1
            columnSpacing: 16
            rowSpacing: 12

            WallpaperPreview {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 144
                imageUrl: root.heroPath ? root.fileUrl(root.heroPath)
                    : root.fileUrl(Quickshell.shellPath("assets/visage.webp"))
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 8
                SettingText {
                    Layout.fillWidth: true
                    text: "Visage Shell"
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontSize.xl
                    font.weight: Font.DemiBold
                }
                SettingText {
                    Layout.fillWidth: true
                    text: root.system?.os || ""
                    visible: !!text
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    SettingButton {
                        filled: true
                        text: Language.text("Тема и акцент")
                        onClicked: root.openPage("appearance")
                    }
                    SettingButton {
                        text: Language.text("Панель и трей")
                        onClicked: root.openPage("panel")
                    }
                }
            }
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: active
        active: Theme.visageStyle && root.foreground
            && Config.appearance.get("theme.visage.overviewVitals", true)
        sourceComponent: VitalsPanel {}
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root.width >= 630 ? 4 : root.width >= 340 ? 2 : 1
        columnSpacing: 8
        rowSpacing: 8
        Repeater {
            model: [
                { id: "monitors", icon: "system", title: Language.text("Мониторы") },
                { id: "audio", icon: "audio", title: Language.text("Звук") },
                { id: "network", icon: "connectivity", title: Language.text("Сеть") },
                { id: "wellbeing", icon: "clock", title: Language.text("Экранное время") }
            ]
            SettingButton {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 69
                cornerRadius: Theme.radius.lg
                symbol: modelData.icon
                textAlignment: Text.AlignLeft
                text: modelData.title
                onClicked: root.openPage(modelData.id)
            }
        }
    }

    SettingText {
        Layout.topMargin: 6
        text: Language.text("Быстрые настройки")
        font.weight: Font.DemiBold
    }

    SettingsCard {
        Layout.fillWidth: true
        implicitHeight: quickRows.implicitHeight + 16

        ColumnLayout {
            id: quickRows
            anchors.fill: parent
            anchors.margins: 8
            spacing: 2

            QuickSetting {
                title: Language.text("Тёмная тема")
                symbol: "moon"
                checked: Theme.isDark
                onToggled: Config.appearance.set("theme.mode", checked ? "dark" : "light")
            }
            QuickSetting {
                title: Language.text("Ночной свет")
                symbol: "sun"
                checked: DeviceSettings.nightMode !== "off"
                onToggled: Config.appearance.set("display.nightMode", checked ? "always" : "off")
            }
            QuickSetting {
                title: Language.text("Не беспокоить")
                symbol: "notifications"
                checked: NotificationCenter.dnd
                enabled: !NotificationCenter.gameDnd
                onToggled: Config.appearance.set("notifications.dnd", checked)
            }
        }
    }

    RowLayout {
        Layout.topMargin: 6
        Layout.fillWidth: true
        SettingText {
            Layout.fillWidth: true
            text: Language.text("Обои")
            font.weight: Font.DemiBold
        }
        SettingButton {
            quiet: true
            text: Language.text("Все обои")
            onClicked: root.openPage("wallpaper")
        }
    }

    GridLayout {
        Layout.fillWidth: true
        visible: root.wallpapers.length > 0
        columns: root.width >= 450 ? 4 : 2
        columnSpacing: 8
        rowSpacing: 8

        Repeater {
            model: root.wallpapers
            Button {
                id: choice
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 74
                Accessible.name: modelData.name
                Accessible.description: modelData.path === root.wallpaper ? Language.text("Выбрано") : ""
                background: WallpaperPreview {
                    imageUrl: choice.modelData.url
                    outlined: choice.visualFocus || choice.hovered || choice.modelData.path === root.wallpaper
                }
                onClicked: Config.setWallpaper("all", modelData.path, "", null)
            }
        }
    }

    SettingsCard {
        Layout.fillWidth: true
        implicitHeight: device.implicitHeight + 32
        ColumnLayout {
            id: device
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 8
            SettingText {
                text: root.system?.device || root.error
                visible: !!text
                color: root.error ? Theme.error : Theme.textPrimary
                font.weight: Font.DemiBold
            }
            BatteryStatus { Layout.fillWidth: true }
        }
    }

    component QuickSetting: Switch {
        id: setting
        required property string title
        required property string symbol
        Layout.fillWidth: true
        implicitHeight: 42
        text: title
        leftPadding: 12
        rightPadding: 12
        spacing: 10
        hoverEnabled: true

        contentItem: RowLayout {

            spacing: 10
            ShellIcon { name: setting.symbol; size: 17 }
            SettingText { Layout.fillWidth: true; Layout.rightMargin: 46; text: setting.title }
        }
        indicator: Rectangle {
            x: setting.width - width - setting.rightPadding
            y: (setting.height - height) / 2
            width: 38
            height: 22
            radius: height / 2
            color: setting.checked ? Theme.primary : Theme.surfaceElevated
            border.width: setting.checked ? 0 : 1
            border.color: Theme.borderStrong
            Rectangle {
                x: setting.checked ? parent.width - width - 4 : 4
                anchors.verticalCenter: parent.verticalCenter
                width: 14
                height: width
                radius: width / 2
                color: setting.checked ? Theme.onPrimary : Theme.textSecondary
            }
        }
        background: Rectangle {
            radius: Theme.radius.md
            color: setting.hovered ? Theme.interactiveHover : "transparent"
            border.width: setting.visualFocus ? 2 : 0
            border.color: Theme.focusRing
        }
    }

    component WallpaperPreview: Rectangle {
        id: preview
        property url imageUrl
        property bool outlined: false
        radius: Theme.radius.lg
        color: Theme.surfaceElevated

        Rectangle {
            id: previewMask
            anchors.fill: parent
            radius: preview.radius
            layer.enabled: true
            visible: false
        }
        Image {
            anchors.fill: parent
            source: preview.imageUrl
            sourceSize.width: Math.ceil(width * 2)
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: previewMask
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: preview.radius
            color: "transparent"
            border.width: preview.outlined ? 2 : 0
            border.color: Theme.primary
        }
    }
}
