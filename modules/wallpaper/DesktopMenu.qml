import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core.config
import qs.core.theme
import qs.core.utils

PanelWindow {
    id: root

    property point menuPosition: Qt.point(0, 0)
    signal requested(string action)

    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "visage-desktop-menu"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    visible: false

    function showAt(x, y) {
        menuPosition = Qt.point(x, y);
        PopupCoordinator.claim(root);
        visible = true;
        surface.forceActiveFocus();
    }

    function hidePopup() {
        visible = false;
    }

    onVisibleChanged: if (!visible) PopupCoordinator.release(root)
    Component.onDestruction: PopupCoordinator.release(root)

    Shortcut {
        sequence: "Escape"
        enabled: root.visible
        onActivated: root.hidePopup()
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.hidePopup()
    }

    RevealMotion { id: entry; active: root.visible; duration: Theme.duration.fast }

    ShellSurface {
        id: surface
        width: Math.min(244, root.width)
        height: actions.implicitHeight + 16
        x: Math.max(0, Math.min(root.menuPosition.x, root.width - width))
        y: Math.max(0, Math.min(root.menuPosition.y, root.height - height))
        radius: Theme.radius.lg
        opacity: entry.progress

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        ColumnLayout {
            id: actions
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
            spacing: 2

            Repeater {
                model: [
                    { action: "wallpapers", title: Language.text("Выбрать обои"), icon: "wallpaper" },
                    { action: "launcher", title: Language.text("Поиск приложений"), icon: "search" },
                    { action: "widgets", title: Language.text("Редактор виджетов"), icon: "desktop" },
                    { action: "settings", title: Language.text("Настройки"), icon: "settings" },
                    { action: "reload", title: Language.text("Перезагрузить Quickshell"), icon: "updates" }
                ]

                TonalButton {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.title
                    symbol: modelData.icon
                    selected: modelData.action === "widgets"
                    quiet: true
                    cornerRadius: Theme.radius.sm
                    textAlignment: Text.AlignLeft
                    onClicked: {
                        root.hidePopup();
                        root.requested(modelData.action);
                    }
                }
            }
        }
    }
}
