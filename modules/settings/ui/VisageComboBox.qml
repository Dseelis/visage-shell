import QtQuick
import QtQuick.Controls.Basic
import qs.components
import qs.core.theme

ComboBox {
    id: control

    padding: 10
    spacing: 8
    hoverEnabled: true
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize.md
    opacity: enabled ? 1 : 0.55

    background: ControlSurface {
        implicitWidth: 154
        implicitHeight: 38
        focused: control.visualFocus || control.popup.visible
        hovered: control.hovered
    }

    contentItem: Text {
        text: control.displayText
        font: control.font
        color: Theme.textPrimary
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    indicator: ShellIcon {
        size: 16
        x: control.mirrored ? control.padding : control.width - width - control.padding
        y: (control.height - height) / 2
        rotation: control.popup.visible ? -90 : 90
        name: "forward"
        color: Theme.textSecondary
    }

    delegate: ItemDelegate {
        id: option
        required property int index
        readonly property bool selected: index === control.currentIndex

        width: ListView.view.width
        implicitHeight: 34
        hoverEnabled: true
        highlighted: index === control.highlightedIndex
        text: control.textAt(index)
        font: control.font

        background: Rectangle {
            radius: Theme.radius.sm
            color: option.highlighted || option.hovered ? Theme.interactiveHover
                : option.selected ? Theme.accentContainer : "transparent"
        }

        contentItem: Text {
            text: option.text
            font: option.font
            color: option.selected ? Theme.onAccentContainer : Theme.textPrimary
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    popup: Popup {
        y: control.height + 4
        width: control.width
        padding: 4
        topMargin: 6
        bottomMargin: 6
        implicitHeight: Math.min(288, contentItem.implicitHeight + topPadding + bottomPadding, control.Window.height - 12)

        background: ControlSurface { color: Theme.surface }
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.delegateModel
            currentIndex: control.highlightedIndex
            ScrollIndicator.vertical: ScrollIndicator {}
        }
    }
}
