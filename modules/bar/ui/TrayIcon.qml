import QtQuick
import qs.core.theme

// Значок приложения в панели. ЛКМ — действие по умолчанию, ПКМ — всегда меню
// (меню приложения + закрепление), СКМ — вторичное действие, колесо — прокрутка.
Rectangle {
    id: root

    required property var item
    property bool atBottom: false
    property bool pinned: false
    property bool canPin: true
    readonly property bool menuOpen: menu.visible
    signal pinToggled()

    Accessible.role: Accessible.Button
    Accessible.name: item.tooltipTitle || item.title || item.id || ""
    Accessible.onPressAction: root.activate()

    property int buttonSize: 28
    property int iconSize: 18
    implicitWidth: buttonSize
    implicitHeight: buttonSize
    radius: height / 2
    color: menu.visible ? Theme.accentContainer
        : hit.containsMouse ? Theme.interactiveHover : "transparent"

    Image {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        sourceSize.width: Math.max(32, root.iconSize * 2)
        sourceSize.height: Math.max(32, root.iconSize * 2)
        source: root.item.icon
        fillMode: Image.PreserveAspectFit
    }

    function openMenu() {
        menu.toggle();
    }

    function activate() {
        if (item.onlyMenu)
            openMenu();
        else
            item.activate();
    }

    MouseArea {
        id: hit
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: event => {
            if (event.button === Qt.RightButton)
                root.openMenu();
            else if (event.button === Qt.MiddleButton)
                root.item.secondaryActivate();
            else
                root.activate();
        }

        onWheel: event => {
            const horizontal = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y);
            const delta = horizontal ? event.angleDelta.x : event.angleDelta.y;
            if (delta !== 0)
                root.item.scroll(delta, horizontal);
        }
    }

    TrayMenu {
        id: menu
        item: root.item
        target: root
        atBottom: root.atBottom
        pinned: root.pinned
        canPin: root.canPin
        onPinToggled: root.pinToggled()
    }
}
