import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.core.config
import qs.core.services
import qs.core.theme

PanelWindow {
    id: root
    readonly property bool leftSide: Config.appearance.get("notifications.position", "right") === "left"
    visible: !!NotificationCenter.toast
    anchors { top: true; left: root.leftSide; right: !root.leftSide }
    margins { top: 52; left: 12; right: 12 }
    implicitWidth: 340
    implicitHeight: Math.max(64, details.implicitHeight + 24)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"

    RevealMotion { id: arrival; active: root.visible; duration: Theme.duration.fast }

    Rectangle {
        opacity: arrival.progress
        transform: Translate { x: Theme.fullMotion ? (root.leftSide ? -18 : 18) * (1 - arrival.progress) : 0 }
        anchors.fill: parent
        radius: Theme.radius.lg
        color: Theme.surfaceElevated
        border.color: Theme.border
        ColumnLayout {
            id: details
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            Text {
                Layout.fillWidth: true
                text: NotificationCenter.toast?.app || ""
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                textFormat: Text.PlainText
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: NotificationCenter.toast?.title || ""
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.bold: true
                textFormat: Text.PlainText
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                readonly property string body: NotificationCenter.toast?.body || ""
                visible: !!body
                text: body
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }
            Rectangle {
                Layout.fillWidth: true
                readonly property string imgSrc: NotificationCenter.toast?.image || ""
                visible: imgSrc.length > 0 && toastImg.status === Image.Ready
                implicitHeight: 150
                radius: Theme.radius.md
                color: Theme.surfaceVariant
                clip: true

                Image {
                    id: toastImg
                    anchors.fill: parent
                    source: parent.imgSrc
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
        }
        MouseArea { anchors.fill: parent; onClicked: NotificationCenter.closeToast() }
    }
}
