import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core.config
import qs.core.theme

ExclusivePopup {
    id: root
    animatedContent: surface

    required property Item target
    signal requested(string action)

    implicitWidth: 244
    implicitHeight: actions.implicitHeight + 16
    anchor.item: target
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Right
    color: "transparent"

    Rectangle {
        id: surface
        anchors.fill: parent
        radius: Theme.radius.lg
        color: Theme.surface
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: root.visible = false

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
                        root.visible = false;
                        root.requested(modelData.action);
                    }
                }
            }
        }
    }
}
