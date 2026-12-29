import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.core.theme

Button {
    id: root
    property string symbol: ""
    property bool selected: false
    property bool filled: false
    property bool quiet: false
    property int iconSize: 18
    property int cornerRadius: Theme.radius.full
    property int textAlignment: Text.AlignHCenter
    readonly property color ink: !enabled ? Theme.textDisabled
        : filled ? Theme.onPrimary : selected ? Theme.onAccentContainer : Theme.textPrimary

    implicitHeight: Math.max(38, label.implicitHeight + 14)
    implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
    leftPadding: text ? 14 : 9
    rightPadding: leftPadding
    hoverEnabled: true
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize.md
    font.weight: Font.Medium

    contentItem: RowLayout {
        spacing: root.symbol && root.text ? 9 : 0
        ShellIcon {
            visible: !!root.symbol
            name: root.symbol
            size: root.iconSize
            color: root.ink
        }
        Text {
            id: label
            visible: !!root.text
            Layout.fillWidth: true
            text: root.text
            font: root.font
            color: root.ink
            horizontalAlignment: root.textAlignment
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    background: Rectangle {
        radius: Math.min(height / 2, root.cornerRadius)
        color: root.filled ? Theme.primary : root.selected ? Theme.accentContainer
            : root.quiet ? "transparent" : Theme.surfaceVariant
        Behavior on color { ColorAnimation { duration: Theme.duration.fast } }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.down ? Theme.interactivePressed : root.hovered ? Theme.interactiveHover : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.duration.fast } }
        }
        border.width: root.visualFocus ? 2 : 0
        border.color: Theme.focusRing
    }
}
