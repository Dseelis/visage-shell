import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core.config
import qs.core.theme

// Контекстное меню значка трея в стиле оболочки. Показывает собственное меню приложения
// (DBusMenu) и всегда добавляет свои действия, поэтому ПКМ работает даже у приложений без меню.
BarPopup {
    id: root
    animatedContent: card

    required property var item
    property bool pinned: false
    property bool canPin: true
    signal pinToggled()
    signal actionTaken()

    readonly property string appTitle: item.tooltipTitle || item.title || item.id || ""

    exclusive: !sideways


    gap: 6
    popupWidth: 248
    popupHeight: Math.min(480, content.implicitHeight + 12)

    component ActionRow: Rectangle {
        id: action
        property string icon: ""
        property string label: ""
        property bool accent: false
        signal activated()

        Layout.fillWidth: true
        implicitHeight: 32
        radius: Theme.radius.sm
        color: actionMouse.pressed ? Theme.interactivePressed
            : actionMouse.containsMouse ? Theme.interactiveHover : "transparent"

        RowLayout {
            anchors {
                fill: parent
                leftMargin: Theme.spacing.sm
                rightMargin: Theme.spacing.sm
            }
            spacing: Theme.spacing.sm
            ShellIcon {
                visible: !!action.icon
                name: action.icon
                size: 16
                color: action.accent ? Theme.primary : Theme.textSecondary
            }
            Text {
                Layout.fillWidth: true
                text: action.label
                color: Theme.textPrimary
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
            }
        }

        MouseArea {
            id: actionMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: action.activated()
        }
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.radius.lg
        color: Theme.surface
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ScrollView {
            anchors {
                fill: parent
                margins: 6
            }
            clip: true
            contentWidth: availableWidth
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            ColumnLayout {
                id: content
                width: parent.width
                spacing: 2

                // Заголовок: значок и имя приложения
                RowLayout {
                    Layout.fillWidth: true
                    Layout.margins: Theme.spacing.sm
                    spacing: Theme.spacing.sm
                    Image {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        source: root.item.icon
                        sourceSize.width: 44
                        sourceSize.height: 44
                        fillMode: Image.PreserveAspectFit
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.appTitle
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.lg
                        font.weight: Theme.fontWeight.bold
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 3
                    implicitHeight: 1
                    color: Theme.borderSubtle
                }

                // Меню самого приложения
                QsMenuOpener {
                    id: opener
                    menu: root.visible && root.item.hasMenu ? root.item.menu : null
                }
                Repeater {
                    id: entries
                    model: opener.children?.values ?? opener.children

                    TrayMenuRow {
                        required property var modelData
                        entry: modelData
                        onDone: {
                            root.visible = false;
                            root.actionTaken();
                        }
                    }
                }
                Text {
                    visible: entries.count === 0
                    Layout.fillWidth: true
                    Layout.margins: Theme.spacing.sm
                    text: Language.text("У приложения нет собственного меню")
                    color: Theme.textTertiary
                    wrapMode: Text.Wrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                }

                // Действия оболочки
                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: 3
                    Layout.bottomMargin: 3
                    implicitHeight: 1
                    color: Theme.borderSubtle
                }
                ActionRow {
                    visible: !root.item.onlyMenu
                    label: Language.text("Открыть")
                    onActivated: {
                        root.visible = false;
                        root.item.activate();
                        root.actionTaken();
                    }
                }
                ActionRow {
                    visible: root.canPin
                    icon: "pin"
                    accent: root.pinned
                    label: root.pinned ? Language.text("Открепить с панели") : Language.text("Закрепить на панели")
                    onActivated: {
                        root.visible = false;
                        root.pinToggled();
                    }
                }
            }
        }
    }
}
