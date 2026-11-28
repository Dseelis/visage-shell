import QtQuick
import qs.core.theme

Rectangle {
    property bool focused: false
    property bool hovered: false

    radius: Theme.amaterasu ? Theme.radius.sm : Theme.radius.md
    color: hovered ? Theme.surfaceElevated : Theme.surfaceVariant
    border.color: focused ? Theme.focusRing : Theme.border
    border.width: focused ? 2 : 1
}
