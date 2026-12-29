import QtQuick
import qs.core.theme

Rectangle {
    property bool focused: false
    property bool hovered: false

    radius: Theme.radius.md
    color: hovered ? Theme.surfaceElevated : Theme.surfaceVariant
    border.color: focused ? Theme.primary : Theme.borderSubtle
    border.width: focused ? 2 : 1

    Behavior on color { ColorAnimation { duration: Theme.duration.fast } }
    Behavior on border.color { ColorAnimation { duration: Theme.duration.fast } }
}
