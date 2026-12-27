import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import qs.core.config
import qs.components
import qs.core.theme

RowLayout {
    id: root

    required property var window
    readonly property bool atBottom: !!window.atBottom
    readonly property var items: SystemTray.items.values
    readonly property var pinned: Config.appearance.get("bar.trayPinned", [])
    readonly property bool hasItems: items.length > 0

    // Панель не должна автоматически скрываться, пока открыт список или любое меню значка.
    property var activeMenus: []
    readonly property bool popupOpen: popup.visible || activeMenus.length > 0

    spacing: 4

    function key(item) {
        return item.id || item.title;
    }

    function label(item) {
        return String(item.title || item.id || "").replace(/_status_icon_\d+$/, "")
            .replace(/^TelegramDesktop$/, "Telegram").replace(/^discord$/, "Discord");
    }

    function isPinned(item) {
        return pinned.includes(key(item));
    }

    function toggle(item) {
        const id = key(item);
        if (id)
            Config.appearance.set("bar.trayPinned", pinned.includes(id) ? pinned.filter(value => value !== id)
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
        implicitWidth: pill.implicitWidth + 6
        implicitHeight: 30
        radius: Theme.radius.full
        color: Theme.surfaceVariant

        RowLayout {
            id: pill
            anchors.centerIn: parent
            spacing: 2

            Repeater {
                model: root.items.filter(item => root.isPinned(item))
                TrayIcon {
                    id: pinnedIcon
                    required property var modelData
                    item: modelData
                    atBottom: root.atBottom
                    pinned: true
                    canPin: !!root.key(modelData)
                    onPinToggled: root.toggle(modelData)
                    onMenuOpenChanged: root.setMenu(pinnedIcon, menuOpen)
                    Component.onDestruction: root.setMenu(pinnedIcon, false)
                }
            }

            Rectangle {
                id: expand
                implicitWidth: 26
                implicitHeight: 26
                radius: Theme.radius.full
                color: popup.visible ? Theme.accentContainer
                    : expandMouse.containsMouse ? Theme.interactiveHover : "transparent"

                ShellIcon {
                    anchors.centerIn: parent
                    name: "forward"
                    size: 16
                    color: popup.visible ? Theme.onAccentContainer : Theme.textSecondary
                    rotation: popup.visible === root.atBottom ? 90 : -90
                    Behavior on rotation { NumberAnimation { duration: Theme.duration.fast } }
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
        popupWidth: 300
        popupHeight: Math.min(400, 64 + root.items.length * 42)
        onClosing: root.closeRowMenus()
        onVisibleChanged: {
            if (!visible)
                root.closeRowMenus();
        }

        Rectangle {
            id: card
            anchors.fill: parent
            radius: Theme.radius.xl
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: Theme.borderSubtle

            ColumnLayout {
                anchors {
                    fill: parent
                    margins: Theme.spacing.md
                }
                spacing: Theme.spacing.sm

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Theme.spacing.xs
                    spacing: Theme.spacing.sm

                    Text {
                        text: Language.text("Фоновые приложения")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.lg
                        font.weight: Theme.fontWeight.bold
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.items.length
                        color: Theme.textTertiary
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize.sm
                    }
                    TonalButton {
                        symbol: "close"
                        quiet: true
                        implicitWidth: 30
                        implicitHeight: 30
                        Accessible.name: Language.text("Закрыть")
                        onClicked: popup.hidePopup()
                    }
                }

                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: availableWidth
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                    ColumnLayout {
                        width: parent.width
                        spacing: 2

                        Repeater {
                            model: root.items

                            Rectangle {
                                id: row
                                required property var modelData
                                readonly property bool pinned: root.isPinned(modelData)

                                Layout.fillWidth: true
                                implicitHeight: 40
                                radius: Theme.radius.md
                                color: rowMouse.pressed ? Theme.interactivePressed
                                    : rowMouse.containsMouse || rowMenu.visible ? Theme.interactiveHover : "transparent"

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: event => {
                                        if (event.button === Qt.RightButton)
                                            rowMenu.toggle();
                                        else if (event.button === Qt.MiddleButton) {
                                            row.modelData.secondaryActivate();
                                            popup.hidePopup();
                                        } else if (row.modelData.onlyMenu)
                                            rowMenu.toggle();
                                        else {
                                            row.modelData.activate();
                                            popup.hidePopup();
                                        }
                                    }
                                }

                                RowLayout {
                                    anchors {
                                        fill: parent
                                        leftMargin: Theme.spacing.sm
                                        rightMargin: Theme.spacing.xs
                                    }
                                    spacing: Theme.spacing.md

                                    Image {
                                        Layout.preferredWidth: 22
                                        Layout.preferredHeight: 22
                                        source: row.modelData.icon
                                        sourceSize.width: 44
                                        sourceSize.height: 44
                                        fillMode: Image.PreserveAspectFit
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.label(row.modelData)
                                        color: Theme.textPrimary
                                        elide: Text.ElideRight
                                        verticalAlignment: Text.AlignVCenter
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize.md
                                    }

                                    Rectangle {
                                        id: pinButton
                                        Accessible.role: Accessible.Button
                                        Accessible.name: Language.text(row.pinned ? "Открепить с панели" : "Закрепить на панели")
                                        Accessible.onPressAction: root.toggle(row.modelData)
                                        implicitWidth: 30
                                        implicitHeight: 30
                                        radius: Theme.radius.full
                                        enabled: !!root.key(row.modelData)
                                        opacity: enabled ? 1 : 0.4
                                        color: row.pinned ? Theme.accentContainer
                                            : pinMouse.containsMouse ? Theme.interactiveHover : "transparent"

                                        ShellIcon {
                                            anchors.centerIn: parent
                                            name: "pin"
                                            size: 16
                                            color: row.pinned ? Theme.onAccentContainer
                                                : pinMouse.containsMouse ? Theme.textPrimary : Theme.textTertiary
                                        }

                                        MouseArea {
                                            id: pinMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.toggle(row.modelData)
                                        }
                                    }
                                }

                                TrayMenu {
                                    id: rowMenu
                                    item: row.modelData
                                    target: row
                                    atBottom: root.atBottom
                                    sideways: true
                                    pinned: row.pinned
                                    canPin: !!root.key(row.modelData)
                                    onPinToggled: root.toggle(row.modelData)
                                    onActionTaken: popup.hidePopup()
                                    onOpening: root.closeRowMenus()
                                    onVisibleChanged: root.setMenu(rowMenu, visible)
                                    Component.onDestruction: root.setMenu(rowMenu, false)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
