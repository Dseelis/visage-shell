import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.components
import "../../bar/ui" as BarUi
import "../../../core/config/BarAppearance.js" as BarAppearance
import qs.core.config
import qs.core.theme

Rectangle {
    id: root

    property string sample: "desktop"
    property bool compact: false
    property var barSettings: Config.appearance.get("bar", {})
    property real sampleOpacity: Theme.surfaceOpacity
    property string wallpaper: Config.appearance.get("wallpaper.path", "")
    property string fit: Config.appearance.get("wallpaper.fit", "cover")
    readonly property bool wide: width >= 440
    readonly property var sections: Config.appearance.get("controls.sections", Config.defaultControlSections)
    readonly property var hiddenSections: Config.appearance.get("controls.hidden", [])
    readonly property var toggles: Config.appearance.get("controls.toggles", Config.defaultControlToggles)
    readonly property var toggleIcons: ({wifi: "connectivity", bluetooth: "bluetooth", dnd: "notifications",
        theme: "appearance", microphone: "microphone", screen: "screenshot"})

    implicitHeight: compact ? 96 : wide ? 226 : 170
    radius: Theme.radius.lg
    color: Theme.background

    function fileUrl(path) {
        const absolute = path.startsWith("~/") ? Quickshell.env("HOME") + path.slice(1) : path;
        return "file://" + absolute.split("/").map(encodeURIComponent).join("/");
    }

    Rectangle {
        id: clipMask
        anchors.fill: parent
        radius: root.radius
        layer.enabled: true
        visible: false
    }
    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: clipMask }

        Image {
            anchors.fill: parent
            source: root.wallpaper ? root.fileUrl(root.wallpaper) : ""
            asynchronous: true
            sourceSize.width: 760
            fillMode: root.fit === "contain" ? Image.PreserveAspectFit
                : root.fit === "fill" ? Image.Stretch : Image.PreserveAspectCrop
        }

        BarPreview {
            visible: root.sample !== "wallpaper"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: settings.side === "bottom" ? undefined : parent.top
            anchors.bottom: settings.side === "bottom" ? parent.bottom : undefined
            height: Math.max(1, Math.round(((settings.height ?? 40) + (settings.margin ?? 0)) * zoom))
            zoom: root.compact ? 0.3 : 0.55
            showBackdrop: false
            settings: root.barSettings
        }

        Item {
            id: dockFrame
            readonly property bool topEdge: root.barSettings.dockSide === "top"
            readonly property string alignment: root.barSettings.dockAlignment ?? "center"
            readonly property real zoom: root.compact ? 0.33 : 0.62
            readonly property real inset: Math.round(BarAppearance.dockInset(root.barSettings) * zoom)
            width: Math.min(parent.width - 16, dock.implicitWidth * zoom)
            height: dock.implicitHeight * zoom
            x: alignment === "left" ? 8 : alignment === "right" ? parent.width - width - 8 : (parent.width - width) / 2
            y: topEdge ? inset : parent.height - height - inset
            visible: root.sample === "dock" || (root.sample === "desktop" && root.barSettings.dockEnabled)
            clip: true

            BarUi.DockContent {
                id: dock
                width: dockFrame.width / dockFrame.zoom
                height: implicitHeight
                dockSize: root.barSettings.dockSize ?? 42
                interactive: false
                enabled: false
                scale: dockFrame.zoom
                transformOrigin: Item.TopLeft
            }
        }

        Rectangle {
            visible: root.sample === "desktop"
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 18
            width: Math.min(parent.width * 0.38, 224)
            height: Math.min(parent.height * 0.55, 126)
            radius: Theme.radius.md
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, root.sampleOpacity)
            border.color: Theme.borderSubtle
            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 6
                ShellIcon { name: "system"; size: 16 }
                Repeater {
                    model: [0.7, 0.58, 0.77]
                    Rectangle {
                        required property real modelData
                        width: parent.width * modelData
                        height: 3
                        radius: 2
                        color: Theme.textSecondary
                    }
                }
            }
        }

        Rectangle {
            id: controls
            visible: root.sample === "desktop" || root.sample === "controls"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: 12
            width: Math.min(parent.width * (root.sample === "controls" ? 0.78 : 0.48), 282)
            height: Math.min(parent.height - 56, content.implicitHeight + 16)
            radius: Theme.radius.lg
            clip: true
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.min(0.95, root.sampleOpacity))
            border.color: Theme.borderSubtle

            ColumnLayout {
                id: content
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 8
                spacing: 5
                Repeater {
                    model: root.sections.filter(section => !root.hiddenSections.includes(section))
                    Loader {
                        required property string modelData
                        Layout.fillWidth: true
                        sourceComponent: modelData === "header" ? heading
                            : modelData === "sliders" ? sliders
                            : modelData === "toggles" ? tiles : sectionCard

                        Component {
                            id: heading
                            RowLayout {
                                SettingText {
                                    Layout.fillWidth: true
                                    text: Language.text("Центр управления")
                                    elide: Text.ElideRight
                                }
                                ShellIcon { name: "power"; size: 13 }
                            }
                        }
                        Component {
                            id: sliders
                            ColumnLayout {
                                spacing: 4
                                Repeater {
                                    model: [0.82, 0.42]
                                    Rectangle {
                                        required property real modelData
                                        Layout.fillWidth: true
                                        implicitHeight: 10
                                        color: Theme.surfaceElevated
                                        radius: 5
                                        Rectangle {
                                            width: parent.width * parent.modelData
                                            height: parent.height
                                            radius: parent.radius
                                            color: Theme.primary
                                        }
                                    }
                                }
                            }
                        }
                        Component {
                            id: tiles
                            GridLayout {
                                columns: root.wide ? 4 : 3
                                columnSpacing: 4
                                rowSpacing: 4
                                Repeater {
                                    model: root.toggles
                                    Rectangle {
                                        required property string modelData
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        implicitHeight: 22
                                        color: Theme.surfaceVariant
                                        radius: 8
                                        ShellIcon {
                                            anchors.centerIn: parent
                                            name: root.toggleIcons[parent.modelData] ?? "settings"
                                            size: 12
                                        }
                                    }
                                }
                            }
                        }
                        Component {
                            id: sectionCard
                            Rectangle {
                                implicitHeight: 8
                                radius: 4
                                color: Theme.surfaceVariant
                            }
                        }
                    }
                }
            }
        }
    }
}
