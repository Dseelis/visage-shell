import QtQuick
import QtQuick.Controls.Material
import Quickshell
import Quickshell.Wayland
import qs.core.theme
import qs.core.config

PanelWindow {
    id: root

    property bool open: false
    property bool suppressFocus: false
    property bool dismissOnOutsideClick: true
    property bool dismissOnEscape: true
    property bool dimBackground: true
    property string placement: "center"
    property string preferredOutput: ""
    property int edgeMargin: 8
    property int verticalMargin: 8

    signal closeRequested()

    default property alias content: container.data

    screen: Quickshell.screens.find(screen => screen.name === preferredOutput)
        ?? Quickshell.screens.find(screen => screen.name === Config.appearance.get("monitors.primary", ""))
        ?? null
    visible: open
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: (open && !suppressFocus) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    RevealMotion { id: appearance; active: root.open }

    Rectangle {
        anchors.fill: parent
        color: root.dimBackground ? Theme.surfaceOverlay : "transparent"
        opacity: root.open ? appearance.progress : 0

        MouseArea {
            anchors.fill: parent
            enabled: root.dismissOnOutsideClick
            onClicked: root.closeRequested()
        }
    }

    FocusScope {
        id: container
        Material.theme: Theme.isDark ? Material.Dark : Material.Light
        Material.accent: Theme.primary
        Material.primary: Theme.primary
        palette.window: Theme.background
        palette.windowText: Theme.textPrimary
        palette.base: Theme.surface
        palette.alternateBase: Theme.surfaceVariant
        palette.button: Theme.surfaceVariant
        palette.buttonText: Theme.textPrimary
        palette.text: Theme.textPrimary
        palette.placeholderText: Theme.textSecondary
        palette.highlight: Theme.primary
        palette.highlightedText: Theme.onPrimary
        palette.accent: Theme.primary
        anchors {
            horizontalCenter: root.placement === "center" ? parent.horizontalCenter : undefined
            verticalCenter: root.placement === "center" ? parent.verticalCenter : undefined
            top: root.placement !== "center" ? parent.top : undefined
            left: root.placement === "left" ? parent.left : undefined
            right: root.placement === "right" ? parent.right : undefined
            leftMargin: root.edgeMargin
            rightMargin: root.edgeMargin
            topMargin: root.verticalMargin
        }
        width: childrenRect.width
        height: childrenRect.height
        focus: root.open
        opacity: appearance.progress
        scale: Theme.fullMotion && root.placement === "center" ? 0.97 + 0.03 * appearance.progress : 1
        transform: Translate {
            x: Theme.fullMotion ? (root.placement === "left" ? -20 : root.placement === "right" ? 20 : 0)
                * (1 - appearance.progress) : 0
            y: Theme.fullMotion && root.placement === "center" ? 12 * (1 - appearance.progress) : 0
        }

        Keys.onEscapePressed: event => {
            if (root.dismissOnEscape) {
                event.accepted = true;
                root.closeRequested();
            }
        }

        MouseArea {
            anchors.fill: parent
            z: -1
            onClicked: {}
        }
    }
}
