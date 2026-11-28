import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.modules.wallpaper
import qs.core.config
import qs.core.compositor
import qs.core.theme
import "../../../core/config/DesktopLayout.js" as Geometry

ColumnLayout {
    id: root
    readonly property var display: Quickshell.screens.find(s => s.name === Config.appearance.get("monitors.primary", ""))
        ?? Quickshell.screens[0]
    readonly property string wallpaper: Config.wallpaperFor(display?.name ?? "",
        Compositor.workspaces.find(w => w.output === display?.name && w.is_active))
    property string selected: "clock"
    property bool snap: true
    property var undo: []
    readonly property var selectedConfig: Config.desktopWidget(selected)
    Connections {
        target: Config
        function onDesktopStyleChanged() { root.undo = []; }
    }

    function change(id, values) {
        const previous = Config.desktopWidget(id);
        if (!Object.keys(values).some(key => values[key] !== previous[key]))
            return;
        undo = undo.concat({id: id, before: previous}).slice(-16);
        Config.writeDesktopWidget(id, Object.assign({}, previous, values));
    }

    function revert() {
        if (!undo.length)
            return;
        const latest = undo[undo.length - 1];
        undo = undo.slice(0, -1);
        Config.writeDesktopWidget(latest.id, latest.before);
    }

    SettingText { text: Language.text("Главный монитор · Перетащите виджеты на эскизе рабочего стола.") }

    Rectangle {
        id: canvas
        Layout.fillWidth: true
        implicitHeight: Math.round(width * ((root.display?.height ?? 1080) / (root.display?.width ?? 1920)))
        color: Theme.background
        radius: Theme.radius.md
        border.color: Theme.border
        clip: true

        Image {
            anchors.fill: parent
            visible: status === Image.Ready
            source: root.wallpaper ? "file://" + root.wallpaper.split("/").map(encodeURIComponent).join("/") : ""
            sourceSize.width: 720
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: 0.74
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right }
            anchors.top: (Theme.amaterasu || Config.appearance.get("bar.side", "top") === "top") ? parent.top : undefined
            anchors.bottom: !Theme.amaterasu && Config.appearance.get("bar.side", "top") === "bottom" ? parent.bottom : undefined
            height: 10
            color: Theme.surface
            border.color: Theme.borderSubtle
        }

        Repeater {
            model: Geometry.kinds
            Rectangle {
                id: block
                required property var modelData
                readonly property var options: Config.desktopWidget(modelData.id)
                property real liveX: -1
                property real liveY: -1
                readonly property bool isClock: modelData.id === "clock"
                width: Math.round(Math.min(canvas.width * 0.66, (isClock ? Theme.amaterasu ? 166 : 62 : 103) * (options.scale ?? 1)))
                height: isClock ? clockPreview.implicitHeight + 6
                    : Math.round(62 * (options.scale ?? 1))
                x: liveX >= 0 ? liveX : Geometry.position(options.x, 12, canvas.width - width)
                y: liveY >= 0 ? liveY : Geometry.position(options.y, isClock ? 19 : Theme.amaterasu ? 95 : 73, canvas.height - height)
                visible: options.enabled
                z: root.selected === modelData.id ? 2 : 1
                radius: Theme.radius.sm
                color: Theme.surface
                border.width: root.selected === modelData.id ? 2 : 1
                border.color: root.selected === modelData.id ? Theme.primary : Theme.borderStrong

                DesktopClock {
                    id: clockPreview
                    visible: block.isClock
                    anchors.centerIn: parent
                    digitSize: Math.round((Theme.amaterasu ? 24 : 27) * (block.options.scale ?? 1))
                    width: Math.min(implicitWidth, Math.max(0, block.width - 6))
                    height: implicitHeight
                }

                Text {
                    visible: !clockPreview.visible
                    anchors.fill: parent
                    anchors.margins: 4
                    textFormat: Text.PlainText
                    text: !block.isClock && Theme.amaterasu ? "稼働状況" : Language.text(block.modelData.title)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.xs
                }

                MouseArea {
                    id: handle
                    anchors.fill: parent
                    preventStealing: true
                    cursorShape: block.options.locked ? Qt.ArrowCursor : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property point offset
                    onPressed: mouse => {
                        root.selected = block.modelData.id;
                        offset = Qt.point(mouse.x, mouse.y);
                    }
                    onPositionChanged: mouse => {
                        if (!pressed || block.options.locked)
                            return;
                        const p = mapToItem(canvas, mouse.x, mouse.y);
                        const width = canvas.width - block.width, height = canvas.height - block.height;
                        block.liveX = Geometry.position(Geometry.normal(p.x - offset.x, width, root.snap), 0, width);
                        block.liveY = Geometry.position(Geometry.normal(p.y - offset.y, height, root.snap), 0, height);
                    }
                    onReleased: {
                        if (block.liveX >= 0)
                            root.change(block.modelData.id, {
                                x: Geometry.normal(block.liveX, canvas.width - block.width, false),
                                y: Geometry.normal(block.liveY, canvas.height - block.height, false)
                            });
                        block.liveX = -1;
                        block.liveY = -1;
                    }
                    onCanceled: { block.liveX = -1; block.liveY = -1; }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Repeater {
            model: Geometry.kinds
            SettingButton {
                required property var modelData
                Layout.fillWidth: true
                text: Language.text(modelData.title)
                selected: root.selected === modelData.id
                onClicked: root.selected = modelData.id
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        VisageSwitch {
            text: Language.text("Показывать")
            checked: root.selectedConfig.enabled
            onToggled: root.change(root.selected, {enabled: checked})
        }
        VisageSwitch {
            text: Language.text("Зафиксировать")
            checked: root.selectedConfig.locked ?? false
            onToggled: root.change(root.selected, {locked: checked})
        }
        VisageSwitch {
            text: Language.text("Привязка к сетке")
            checked: root.snap
            onToggled: root.snap = checked
        }
    }
    RowLayout {
        Layout.fillWidth: true
        SettingText { text: Language.text("Размер, %") }
        VisageSpinBox {
            from: 60; to: 150; stepSize: 5
            value: Math.round(100 * (root.selectedConfig.scale ?? 1))
            onValueModified: root.change(root.selected, {scale: value / 100})
        }
        SettingButton {
            text: Language.text("Отменить")
            enabled: root.undo.length > 0
            onClicked: root.revert()
        }
    }
}
