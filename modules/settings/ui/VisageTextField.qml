import QtQuick
import QtQuick.Controls.Basic
import qs.core.theme

TextField {
    id: control

    padding: 10
    hoverEnabled: true
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize.md
    color: enabled ? Theme.textPrimary : Theme.textDisabled
    placeholderTextColor: Theme.textTertiary
    selectionColor: Theme.accentContainer
    selectedTextColor: Theme.onAccentContainer

    background: ControlSurface {
        implicitWidth: 154
        implicitHeight: 36
        focused: control.activeFocus
        hovered: control.hovered
    }
}
