import QtQuick
import qs.components
import qs.core.theme

TonalButton {
    id: root

    property bool preview: false

    padding: 0
    contentItem: Item {
        ShellIcon {
            anchors.centerIn: parent
            name: root.symbol
            size: root.iconSize
            color: root.preview ? Theme.textPrimary : root.ink
        }
    }
}
