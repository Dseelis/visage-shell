import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.Basic.impl
import qs.core.theme

SpinBox {
    id: control

    hoverEnabled: true
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize.md
    opacity: enabled ? 1 : 0.55

    background: ControlSurface {
        implicitWidth: 112
        implicitHeight: 36
        hovered: control.hovered
        focused: control.visualFocus || control.contentItem.activeFocus
    }

    contentItem: TextInput {
        z: 2
        text: control.displayText
        font: control.font
        color: Theme.textPrimary
        selectionColor: Theme.accentContainer
        selectedTextColor: Theme.onAccentContainer
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        clip: true
        readOnly: !control.editable
        validator: control.validator
        inputMethodHints: control.inputMethodHints

        ContextMenu.menu: TextEditingContextMenu {
            editor: parent
        }
    }

    component Step: Rectangle {
        property string symbol
        property bool pressed
        property bool hovered

        y: 3
        height: control.height - 6
        implicitWidth: 29
        radius: height / 2
        color: pressed ? Theme.interactivePressed : hovered ? Theme.interactiveHover : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.duration.fast } }

        Text {
            anchors.centerIn: parent
            text: parent.symbol
            color: parent.enabled ? Theme.textPrimary : Theme.textDisabled
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize.lg
        }
    }

    down.indicator: Step {
        x: control.mirrored ? control.width - width - 3 : 3
        pressed: control.down.pressed
        hovered: control.down.hovered
        symbol: "−"
    }

    up.indicator: Step {
        x: control.mirrored ? 3 : control.width - width - 3
        pressed: control.up.pressed
        hovered: control.up.hovered
        symbol: "+"
    }
}
