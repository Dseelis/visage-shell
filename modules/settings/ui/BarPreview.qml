import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core.config
import qs.core.theme
import "../../bar/ui" as BarUi
import "../../../core/config/BarAppearance.js" as Appearance
import "../../../core/config/BarLayout.js" as LayoutModel

Rectangle {
    id: root

    required property var settings
    property bool miniature: false
    property bool showBackdrop: true
    property real zoom: miniature ? 0.4 : 0.72
    readonly property bool atBottom: settings.side === "bottom"
    readonly property string shape: Appearance.shape(settings)
    readonly property string itemStyle: settings.itemStyle ?? "pills"
    readonly property bool edgeFlow: settings.edgeFlow ?? false
    readonly property real fillOpacity: settings.opacity ?? 95
    readonly property color bodyColor: Appearance.color(Theme.surface, fillOpacity)
    readonly property color highlightColor: Appearance.color(Theme.surfaceVariant, fillOpacity)
    readonly property var lanes: LayoutModel.arrange(Config.barItems, id => Config.barZone(id))

    implicitHeight: miniature ? 43 : 112
    radius: Theme.radius.md
    color: showBackdrop ? Theme.background : "transparent"
    clip: true
    gradient: showBackdrop ? wallpaperTint : null
    Gradient {
        id: wallpaperTint
        GradientStop { position: 0; color: Theme.accentContainer }
        GradientStop { position: 1; color: Theme.background }
    }

    Item {
        id: sample
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: root.atBottom ? undefined : parent.top
        anchors.bottom: root.atBottom ? parent.bottom : undefined
        anchors.topMargin: root.shape === "hug" ? 0 : Math.round((root.settings.margin ?? 0) * root.zoom)
        anchors.bottomMargin: anchors.topMargin
        width: parent.width * (root.shape === "hug" ? 1 : (root.settings.width ?? 100) / 100)
        height: Math.round((root.settings.height ?? 40) * root.zoom)
        readonly property real cornerRadius: (root.settings.radius ?? Theme.radius.lg) * root.zoom

        BarUi.PanelBackground {
            anchors.fill: parent
            visible: root.itemStyle !== "clean" && !root.edgeFlow && root.shape !== "islands"
            style: root.shape
            atBottom: root.atBottom
            cornerRadius: sample.cornerRadius
            fillColor: root.bodyColor
            highlightColor: root.highlightColor
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 3
            anchors.rightMargin: 3
            spacing: 3

            Repeater {
                model: ["left", "center", "right"]
                Item {
                    id: lane
                    required property string modelData
                    readonly property var widgets: root.lanes[modelData]
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1

                    Rectangle {
                        id: group
                        visible: lane.widgets.length > 0
                        width: Math.min(parent.width, items.implicitWidth + (root.miniature ? 8 : 12))
                        height: Math.max(1, parent.height - (root.edgeFlow ? 0 : 3))
                        x: lane.modelData === "left" ? 0 : lane.modelData === "right" ? parent.width - width : (parent.width - width) / 2
                        anchors.verticalCenter: parent.verticalCenter
                        radius: Math.min(height / 2, sample.cornerRadius)
                        color: root.itemStyle !== "pills" || root.edgeFlow ? "transparent"
                            : root.shape === "islands" ? root.bodyColor
                            : root.shape === "float" || root.shape === "hug" || lane.modelData === "center" ? root.highlightColor : "transparent"
                        clip: !root.edgeFlow

                        BarUi.PanelDrop {
                            anchors.fill: parent
                            visible: root.edgeFlow && root.itemStyle === "pills"
                            atBottom: root.atBottom
                            fillColor: root.bodyColor
                            flushLeft: false
                            flushRight: false
                        }

                        Row {
                            id: items
                            anchors.centerIn: parent
                            spacing: root.miniature ? 2 : 5
                            Repeater {
                                model: root.miniature ? lane.widgets.slice(0, 2) : lane.widgets
                                delegate: ShellIcon {
                                    required property string modelData
                                    name: LayoutModel.describe(modelData).icon
                                    size: root.miniature ? 7 : 13
                                    color: modelData === "controls" ? Theme.primary : Theme.textPrimary
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
