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
        Behavior on rotation {
            NumberAnimation {
                duration: Theme.duration.normal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.expressiveBezier
            }
        }
    }

    delegate: ItemDelegate {
        id: option
        required property int index
        readonly property bool selected: index === control.currentIndex

        width: ListView.view.width
        implicitHeight: 36
        hoverEnabled: true
        highlighted: index === control.highlightedIndex
        text: control.textAt(index)
        font: control.font

        background: Rectangle {
            radius: Theme.radius.md
            color: option.highlighted || option.hovered ? Theme.interactiveHover
                : option.selected ? Theme.accentContainer : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.duration.fast } }
        }

        contentItem: Text {
            text: option.text
            font.family: option.font.family
            font.pixelSize: option.font.pixelSize
            font.weight: option.selected ? Font.Medium : Font.Normal
            color: option.selected ? Theme.onAccentContainer : Theme.textPrimary
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    popup: Popup {
        y: control.height + 4
        width: control.width
        padding: 6
        topMargin: 6
        bottomMargin: 6
        implicitHeight: Math.min(288, contentItem.implicitHeight + topPadding + bottomPadding, control.Window.height - 12)

        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.duration.fast }
                NumberAnimation {
                    property: "y"
                    from: control.height - 4
                    to: control.height + 4
                    duration: Theme.duration.normal
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.expressiveBezier
                }
            }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Math.round(Theme.duration.fast * 0.8) }
        }

        background: ControlSurface {
            color: Theme.surface
            radius: Theme.radius.lg
        }
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.delegateModel
            currentIndex: control.highlightedIndex
            spacing: 2
            ScrollIndicator.vertical: ScrollIndicator {}
        }
    }
}
