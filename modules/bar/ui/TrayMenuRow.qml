import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core.theme

// Одна строка меню приложения из трея (QsMenuEntry): обычный пункт, разделитель,
// чекбокс/радиокнопка или вложенное подменю (раскрывается прямо в списке).
ColumnLayout {
    id: root

    required property var entry
    property int depth: 0
    property bool expanded: false
    signal done()

    readonly property bool separator: !!entry && entry.isSeparator
    readonly property bool checkable: !!entry && entry.buttonType !== QsMenuButtonType.None
    readonly property bool checked: checkable && entry.checkState === Qt.Checked

    Layout.fillWidth: true
    spacing: 2

    Rectangle {
        visible: root.separator
        Layout.fillWidth: true
        Layout.topMargin: 3
        Layout.bottomMargin: 3
        implicitHeight: 1
        color: Theme.borderSubtle
    }

    Rectangle {
        id: box
        visible: !root.separator
        Layout.fillWidth: true
        implicitHeight: 32
        radius: Theme.radius.sm
        opacity: root.entry && root.entry.enabled ? 1 : 0.45
        color: !root.entry || !root.entry.enabled ? "transparent"
            : mouse.pressed ? Theme.interactivePressed
            : mouse.containsMouse ? Theme.interactiveHover : "transparent"

        RowLayout {
            anchors {
                fill: parent
                leftMargin: Theme.spacing.sm + root.depth * 14
                rightMargin: Theme.spacing.sm
            }
            spacing: Theme.spacing.sm

            Item {
                visible: root.checkable
                implicitWidth: 16
                implicitHeight: 16

                ShellIcon {
                    anchors.fill: parent
                    visible: root.checked && root.entry.buttonType === QsMenuButtonType.CheckBox
                    name: "check"
                    size: 16
                    color: Theme.primary
                }
                Rectangle {
                    anchors.centerIn: parent
                    visible: root.checked && root.entry.buttonType === QsMenuButtonType.RadioButton
                    width: 8
                    height: 8
                    radius: 4
                    color: Theme.primary
                }
            }

            Image {
                visible: root.entry && root.entry.icon !== ""
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18
                source: root.entry ? root.entry.icon : ""
                sourceSize.width: 36
                sourceSize.height: 36
                fillMode: Image.PreserveAspectFit
            }

            Text {
                Layout.fillWidth: true
                text: root.entry ? root.entry.text : ""
                color: Theme.textPrimary
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
            }

            ShellIcon {
                visible: root.entry && root.entry.hasChildren
                name: "forward"
                size: 14
                color: Theme.textSecondary
                rotation: root.expanded ? 90 : 0
                Behavior on rotation { NumberAnimation { duration: Theme.duration.fast } }
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: !!root.entry && root.entry.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (root.entry.hasChildren) {
                    root.expanded = !root.expanded;
                } else {
                    root.entry.triggered();
                    root.done();
                }
            }
        }
    }

    QsMenuOpener {
        id: sub
        menu: root.expanded && root.entry && root.entry.hasChildren ? root.entry : null
    }

    // Подменю: строка создаётся через Loader по имени файла, потому что QML не позволяет
    // типу напрямую содержать самого себя.
    Repeater {
        model: root.expanded ? (sub.children?.values ?? sub.children) : []

        Loader {
            id: child
            required property var modelData
            Layout.fillWidth: true
            Component.onCompleted: setSource("TrayMenuRow.qml", {
                "entry": child.modelData,
                "depth": root.depth + 1
            })

            Connections {
                target: child.item
                ignoreUnknownSignals: true
                function onDone() { root.done(); }
            }
        }
    }
}
