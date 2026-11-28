import QtQuick
import qs.core.theme

Rectangle {
    id: root

    required property var workspace
    signal focusRequested()

    implicitWidth: workspace.is_active
        ? Math.max(38, label.implicitWidth + Theme.spacing.lg)
        : Math.max(22, label.implicitWidth + Theme.spacing.md)
    implicitHeight: 26
    radius: Theme.radius.full

    color: workspace.is_active ? Theme.primary
         : mouse.containsMouse ? Theme.interactiveHover
         : "transparent"
    border.width: workspace.is_focused && !workspace.is_active ? Theme.borderWidth : 0
    border.color: Theme.accent

    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.duration.fast; easing.type: Theme.easing }
    }
    Behavior on color {
        ColorAnimation { duration: Theme.duration.fast; easing.type: Theme.easing }
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.workspace.name?.startsWith("visage-") ? root.workspace.name.slice(7)
            : root.workspace.name || root.workspace.idx
        color: root.workspace.is_active ? Theme.onPrimary
             : root.workspace.is_urgent ? Theme.error
             : Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize.sm
        font.weight: root.workspace.is_active ? Theme.fontWeight.bold : Theme.fontWeight.medium
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.focusRequested()
    }
}
