import QtQuick
import QtQuick.Controls.Basic
import qs.core.theme

Switch {
    id: control

    hoverEnabled: true
    padding: 2
    spacing: 10
    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            Math.max(implicitContentWidth, indicator.implicitWidth) + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             Math.max(implicitContentHeight, indicator.implicitHeight) + topPadding + bottomPadding)
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize.md
    opacity: enabled ? 1 : 0.55

    indicator: Rectangle {
        implicitWidth: 38
        implicitHeight: 23
        x: control.mirrored ? control.width - width - control.rightPadding : control.leftPadding
        y: (control.height - height) / 2
        radius: height / 2
        color: control.checked ? Theme.primary : control.hovered ? Theme.surfaceElevated : Theme.surfaceVariant
        border.color: control.visualFocus ? Theme.focusRing : control.checked ? Theme.primary : Theme.borderStrong
        border.width: control.visualFocus ? 2 : 1
        Behavior on color { ColorAnimation { duration: Theme.duration.fast } }

        Rectangle {
            width: 15
            height: 15
            radius: height / 2
            anchors.verticalCenter: parent.verticalCenter
            x: control.checked !== control.mirrored ? parent.width - width - 4 : 4
            color: control.checked ? Theme.onPrimary : Theme.textSecondary
            Behavior on x { NumberAnimation { duration: Theme.duration.fast } }
        }
    }

    contentItem: Text {
        text: control.text
        font: control.font
        color: Theme.textPrimary
        verticalAlignment: Text.AlignVCenter
        leftPadding: control.mirrored || !text ? 0 : control.indicator.width + control.spacing
        rightPadding: !control.mirrored || !text ? 0 : control.indicator.width + control.spacing
    }
}
