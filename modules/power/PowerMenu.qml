import QtQuick
import qs.core.config
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core.theme

OverlayWindow {
    id: root

    property int selectedIndex: 0

    // Экран ожидания запускает оболочка (shell.qml), а не внешняя команда.
    signal screensaverRequested()

    readonly property var actions: [
        { id: "suspend",  label: Language.text("Спящий режим"),     hint: "1", danger: false, cmd: ["systemctl", "suspend"] },
        { id: "reboot",   label: Language.text("Перезагрузить"),    hint: "2", danger: false, cmd: ["systemctl", "reboot"] },
        { id: "poweroff", label: Language.text("Выключить компьютер"), hint: "3", danger: true,  cmd: ["systemctl", "poweroff"] },
        { id: "logout",   label: Language.text("Выйти из сессии"),  hint: "4", danger: false, cmd: ["niri", "msg", "action", "quit", "--skip-confirmation"] },
        { id: "screensaver", label: Language.text("Экран ожидания"), hint: "5", danger: false, cmd: [] }
    ]

    function trigger(index) {
        if (index < 0 || index >= actions.length)
            return;
        const action = actions[index];
        if (action.id === "screensaver") {
            root.screensaverRequested();
            return;
        }
        const cmd = action.cmd;
        root.closeRequested();
        Quickshell.execDetached(cmd);
    }

    onOpenChanged: {
        if (open) {
            selectedIndex = 0;
            card.forceActiveFocus();
        }
    }

    Rectangle {
        id: card
        width: 340
        implicitHeight: layout.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surface
        border.width: Theme.borderWidth
        border.color: Theme.border
        focus: root.open

        Keys.onUpPressed: selectedIndex = (selectedIndex - 1 + actions.length) % actions.length
        Keys.onDownPressed: selectedIndex = (selectedIndex + 1) % actions.length
        Keys.onReturnPressed: root.trigger(selectedIndex)
        Keys.onEnterPressed: root.trigger(selectedIndex)
        Keys.onPressed: event => {
            if (event.key >= Qt.Key_1 && event.key < Qt.Key_1 + actions.length) {
                event.accepted = true;
                root.trigger(event.key - Qt.Key_1);
            }
        }

        ColumnLayout {
            id: layout
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: Theme.spacing.lg
            }
            spacing: Theme.spacing.sm

            Text {
                Layout.fillWidth: true
                Layout.bottomMargin: Theme.spacing.xs
                text: Language.text("Питание и сессия")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.lg
                font.weight: Theme.fontWeight.bold
            }

            Repeater {
                model: root.actions
                delegate: Rectangle {
                    required property var modelData
                    required property int index

                    readonly property bool active: root.selectedIndex === index || rowMouse.containsMouse

                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: Theme.radius.sm
                    color: active ? (modelData.danger ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.16) : Theme.accentContainer)
                                  : Theme.surfaceVariant
                    border.width: Theme.borderWidth
                    border.color: active ? (modelData.danger ? Theme.error : Theme.accent) : Theme.borderSubtle

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.md
                        anchors.rightMargin: Theme.spacing.md

                        Text {
                            Layout.fillWidth: true
                            text: modelData.label
                            color: modelData.danger && active ? Theme.error
                                 : active ? Theme.onAccentContainer : Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.md
                            font.weight: active ? Theme.fontWeight.medium : Theme.fontWeight.regular
                        }

                        Text {
                            text: modelData.hint
                            color: Theme.textTertiary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.xs
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectedIndex = index
                        onClicked: root.trigger(index)
                    }
                }
            }
        }
    }
}
