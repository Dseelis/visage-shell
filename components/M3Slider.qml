import QtQuick
import QtQuick.Controls.Basic
import qs.core.theme

Slider {
    id: control

    property string trackIcon: ""

    implicitWidth: 180
    implicitHeight: trackIcon ? 48 : 28
    hoverEnabled: true
    opacity: enabled ? 1 : 0.5

    readonly property real gap: 5
    readonly property real trackHeight: trackIcon ? 36 : 8
    readonly property real thumbW: control.pressed ? 3 : 4
    readonly property real thumbH: control.trackIcon ? (control.pressed ? 44 : 42)
        : control.pressed ? 24 : control.hovered ? 22 : 20
    readonly property real handleCenter: background.x + control.visualPosition * control.availableWidth

    background: Item {
        x: control.leftPadding
        y: control.topPadding + (control.availableHeight - height) / 2
        width: control.availableWidth
        height: control.trackHeight

        // Active track (left side up to handle gap)
        Rectangle {
            x: 0
            y: 0
            width: Math.max(0, control.visualPosition * parent.width - control.gap)
            height: parent.height
            radius: height / 2
            color: Theme.primary
            Behavior on color { ColorAnimation { duration: Theme.duration.fast } }
        }

        // Inactive track (right side after handle gap)
        Rectangle {
            readonly property real startX: Math.min(parent.width, control.visualPosition * parent.width + control.gap)
            x: startX
            y: 0
            width: Math.max(0, parent.width - startX)
            height: parent.height
            radius: height / 2
            color: Theme.surfaceElevated
            border.width: control.trackIcon ? 0 : 1
            border.color: Theme.borderSubtle
        }

        // End stop dot (signature M3 touch)
        Rectangle {
            visible: !control.trackIcon && control.visualPosition < 0.94
            anchors.right: parent.right
            anchors.rightMargin: 2
            anchors.verticalCenter: parent.verticalCenter
            width: 4
            height: 4
            radius: 2
            color: Theme.primary
            opacity: 0.7
        }

        ShellIcon {
            visible: !!control.trackIcon
            anchors.right: parent.right
            anchors.rightMargin: 13
            anchors.verticalCenter: parent.verticalCenter
            name: control.trackIcon
            size: 17
            color: control.visualPosition * parent.width - control.gap >= x + width
                ? Theme.onPrimary : Theme.textPrimary
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * control.availableWidth - width / 2
        y: control.topPadding + (control.availableHeight - height) / 2
        width: control.thumbW
        height: control.thumbH
        radius: width / 2
        color: Theme.primary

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
    }
}
