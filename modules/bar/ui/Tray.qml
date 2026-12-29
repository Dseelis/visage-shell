import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import qs.core.config
import qs.components
import qs.core.theme

Item {
    id: root

    required property var window
    property int itemHeight: 30
    property int iconSize: 18
    readonly property bool atBottom: !!window.atBottom
    readonly property var items: SystemTray.items.values
    readonly property var pinned: Config.appearance.get("bar.trayPinned", [])
    readonly property bool hasItems: items.length > 0
    readonly property var pinnedItems: items.filter(item => isPinned(item))
    readonly property int gridCols: Math.max(1, Math.min(4, items.length))
    readonly property int gridRows: Math.max(1, Math.ceil(items.length / gridCols))
    readonly property int tileSize: 36
    readonly property int tileGap: 6
    readonly property int cardPad: 8

    // Keep the bar expanded while the tray drawer or any icon menu is open.
    property var activeMenus: []
    property var hoveredItem: null
    readonly property bool popupOpen: popup.visible || activeMenus.length > 0

    implicitWidth: pill.implicitWidth
    implicitHeight: root.itemHeight

    function key(item) {
        return item ? (item.id || item.title) : "";
    }

    function label(item) {
        if (!item)
            return "";
        return String(item.title || item.id || "").replace(/_status_icon_\d+$/, "")
            .replace(/^TelegramDesktop$/, "Telegram").replace(/^discord$/, "Discord");
    }

    function isPinned(item) {
        return pinned.includes(key(item));
    }

    function toggle(item) {
        const id = key(item);
        if (id)
            Config.appearance.set("bar.trayPinned", pinned.includes(id)
                ? pinned.filter(value => value !== id)
                : pinned.concat(id));
    }

    function closeRowMenus() {
        for (const menu of activeMenus.slice()) {
            if (menu.sideways)
                menu.hidePopup();
        }
    }

    function setMenu(owner, visible) {
        const next = activeMenus.filter(value => value !== owner);
        activeMenus = visible ? next.concat(owner) : next;
    }

    Rectangle {
        id: pill
        anchors.centerIn: parent
        implicitWidth: pillRow.implicitWidth + (root.itemHeight <= 22 ? 4 : 6)
        implicitHeight: root.itemHeight
        radius: height / 2
        color: Theme.surfaceVariant

        RowLayout {
            id: pillRow
            anchors.centerIn: parent
            spacing: 2

            Repeater {
                model: root.pinnedItems
                TrayIcon {
                    id: pinnedIcon
                    required property var modelData
                    item: modelData
                    atBottom: root.atBottom
                    buttonSize: Math.max(16, root.itemHeight - 4)
                    iconSize: root.iconSize
                    pinned: true
                    canPin: !!root.key(modelData)
                    onPinToggled: root.toggle(modelData)
                    onMenuOpenChanged: root.setMenu(pinnedIcon, menuOpen)
                    Component.onDestruction: root.setMenu(pinnedIcon, false)
                }
            }

            Rectangle {
                id: expand
                implicitWidth: Math.max(16, root.itemHeight - 4)
                implicitHeight: Math.max(16, root.itemHeight - 4)
                radius: height / 2
                color: popup.visible ? Theme.accentContainer
                    : expandMouse.containsMouse ? Theme.interactiveHover : "transparent"

                Behavior on color {
                    ColorAnimation { duration: Theme.duration.fast }
                }

                ShellIcon {
                    anchors.centerIn: parent
                    name: "forward"
                    size: Math.max(11, Math.round(root.iconSize * 0.78))
                    color: popup.visible ? Theme.onAccentContainer : Theme.textSecondary
                    rotation: popup.visible === root.atBottom ? 90 : -90
                    Behavior on rotation {
                        NumberAnimation {
                            duration: Theme.duration.normal
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.expressiveBezier
                        }
                    }
                }

                MouseArea {
                    id: expandMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: popup.toggle()
                }
            }
        }
    }

    BarPopup {
        id: popup
        animatedContent: card
        target: expand
        atBottom: root.atBottom
        popupWidth: Math.max(132, root.gridCols * root.tileSize + (root.gridCols - 1) * root.tileGap + root.cardPad * 2)
        popupHeight: Math.min(280, root.gridRows * root.tileSize + (root.gridRows - 1) * root.tileGap + root.cardPad * 2 + 44)
        onClosing: {
            root.closeRowMenus();
            root.hoveredItem = null;
        }
        onVisibleChanged: {
            if (!visible) {
                root.closeRowMenus();
                root.hoveredItem = null;
            }
        }

        Rectangle {
            id: card
            anchors.fill: parent
            radius: Math.max(10, Theme.radius.xl)
            color: Theme.surface
            border.width: Math.max(1, Theme.borderWidth)
            border.color: Theme.borderSubtle

            ColumnLayout {
                anchors {
                    fill: parent
                    margins: root.cardPad
                }
                spacing: 4

                GridLayout {
                    Layout.alignment: Qt.AlignHCenter
                    columns: root.gridCols
                    columnSpacing: root.tileGap
                    rowSpacing: root.tileGap

                    Repeater {
                        model: root.items

                        Rectangle {
                            id: tile
                            required property var modelData
                            readonly property bool pinned: root.isPinned(modelData)

                            Layout.preferredWidth: root.tileSize
                            Layout.preferredHeight: root.tileSize
                            radius: 10
                            scale: tileMouse.pressed ? 0.90 : tileMouse.containsMouse ? 1.07 : 1.0
                            color: tileMouse.pressed ? Theme.interactivePressed
                                : tileMouse.containsMouse || tileMenu.visible ? Theme.interactiveHover
                                : pinned ? Theme.surfaceVariant : "transparent"

                            Behavior on scale {
                                NumberAnimation {
                                    duration: Theme.duration.fast
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theme.expressiveBezier
                                }
                            }
                            Behavior on color {
                                ColorAnimation { duration: Theme.duration.fast }
                            }

                            Image {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: tile.pinned ? -2 : 0
                                width: 20
                                height: 20
                                source: tile.modelData.icon
                                sourceSize.width: 40
                                sourceSize.height: 40
                                fillMode: Image.PreserveAspectFit
                            }

                            Rectangle {
                                visible: tile.pinned
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 3
                                width: 4
                                height: 4
                                radius: 2
                                color: Theme.primary
                            }

                            MouseArea {
                                id: tileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.hoveredItem = tile.modelData
                                onExited: {
                                    if (root.hoveredItem === tile.modelData)
                                        root.hoveredItem = null;
                                }
                                onClicked: event => {
                                    if (event.button === Qt.RightButton)
                                        tileMenu.toggle();
                                    else if (event.button === Qt.MiddleButton) {
                                        tile.modelData.secondaryActivate();
                                        popup.hidePopup();
                                    } else if (tile.modelData.onlyMenu)
                                        tileMenu.toggle();
                                    else {
                                        tile.modelData.activate();
                                        popup.hidePopup();
                                    }
                                }
                            }

                            TrayMenu {
                                id: tileMenu
                                item: tile.modelData
                                target: tile
                                atBottom: root.atBottom
                                sideways: true
                                pinned: tile.pinned
                                canPin: !!root.key(tile.modelData)
                                onPinToggled: root.toggle(tile.modelData)
                                onActionTaken: popup.hidePopup()
                                onOpening: root.closeRowMenus()
                                onVisibleChanged: root.setMenu(tileMenu, visible)
                                Component.onDestruction: root.setMenu(tileMenu, false)
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.borderSubtle
                    opacity: 0.7
                }

                RowLayout {
                    Layout.fillWidth: true
                    implicitHeight: 18
                    spacing: 4

                    Text {
                        Layout.fillWidth: true
                        text: root.hoveredItem ? root.label(root.hoveredItem) : Language.text("Трей") + " · " + root.items.length
                        color: root.hoveredItem ? Theme.textPrimary : Theme.textTertiary
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.max(10, Theme.fontSize.sm - 1)
                        font.weight: root.hoveredItem ? Font.Medium : Font.Normal
                        elide: Text.ElideRight
                        horizontalAlignment: root.hoveredItem ? Text.AlignLeft : Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }
}
