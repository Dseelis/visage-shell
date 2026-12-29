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
        implicitWidth: 46
        implicitHeight: 26
        x: control.mirrored ? control.width - width - control.rightPadding : control.leftPadding
        y: (control.height - height) / 2
        radius: height / 2
        color: control.checked ? Theme.primary : control.hovered ? Theme.surfaceElevated : Theme.surfaceVariant
        border.color: control.visualFocus ? Theme.focusRing : control.checked ? Theme.primary : Theme.borderStrong
        border.width: control.visualFocus ? 2 : control.checked ? 0 : 1.5
        Behavior on color { ColorAnimation { duration: Theme.duration.fast } }
        Behavior on border.color { ColorAnimation { duration: Theme.duration.fast } }

        Rectangle {
            readonly property real thumbSize: control.pressed ? 22 : control.checked ? 20 : 14
            width: thumbSize
            height: thumbSize
            radius: height / 2
            anchors.verticalCenter: parent.verticalCenter
            x: control.checked !== control.mirrored
                ? parent.width - width - (control.pressed ? 2 : 3)
                : (control.pressed ? 2 : 6)
            color: control.checked ? Theme.onPrimary : Theme.textSecondary
            Behavior on width {
                NumberAnimation {
                    duration: Theme.duration.fast
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.expressiveBezier
                }
            }
            Behavior on height {
                NumberAnimation {
                    duration: Theme.duration.fast
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.expressiveBezier
                }
            }
            Behavior on x {
                NumberAnimation {
                    duration: Theme.duration.normal
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.expressiveBezier
                }
            }
            Behavior on color { ColorAnimation { duration: Theme.duration.fast } }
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
