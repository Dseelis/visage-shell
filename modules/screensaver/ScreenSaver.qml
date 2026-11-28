pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core.config
import qs.core.theme
import "Art.js" as Art

Variants {
    id: saver
    signal dismissed()
    model: Quickshell.screens
    readonly property var primary: Quickshell.screens.find(s => s.name === Config.appearance.get("monitors.primary", "")) ?? Quickshell.screens[0]

    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "visage-screensaver"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: modelData === saver.primary ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: Theme.tintedSurface("#060608", 0.035)

        Repeater {
            model: Theme.fullMotion ? 12 : 0
            Text {
                id: spark
                required property int index
                readonly property real lane: (index + Math.random()) / 12
                x: lane * win.width
                text: index % 3 ? "✦" : "♡"
                font.pixelSize: 10 + 4 * (index % 4)
                color: art.ink
                opacity: 0.12 + 0.04 * (index % 4)
                NumberAnimation on y {
                    from: win.height
                    to: -spark.height
                    duration: 18000 + spark.index * 1270
                    loops: Animation.Infinite
                    running: true
                    Component.onCompleted: currentTime = Math.random() * duration
                }
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: Theme.spacing.lg
            AsciiArt {
                id: art
                anchors.horizontalCenter: parent.horizontalCenter
                text: Art.displayText(Config.appearance.get("idle.art", ""))
                maxWidth: win.width * 0.86
                maxHeight: win.height * 0.52
                effect: Config.appearance.get("idle.effect", "random")
                palette: Config.appearance.get("idle.palette", "accent")
            }
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(clock.date, "HH:mm")
                color: art.paleInk
                font.family: Theme.fontMono
                font.pixelSize: 30 * Theme.textScale
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: clock.date.toLocaleDateString(Qt.locale(Language.code), "dddd, d MMMM")
                color: art.ink
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.lg
            }
        }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                event.accepted = true;
                if (!event.isAutoRepeat)
                    saver.dismissed();
            }
            MouseArea {
                id: pointer
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.AllButtons
                cursorShape: Qt.BlankCursor
                property point origin: Qt.point(-1, -1)
                Timer {
                    id: settle
                    running: true
                    interval: 350
                }
                onPositionChanged: event => {
                    if (settle.running || origin.x < 0)
                        origin = Qt.point(event.x, event.y);
                    else if (Math.abs(event.x - origin.x) + Math.abs(event.y - origin.y) > 4)
                        saver.dismissed();
                }
                onPressed: saver.dismissed()
                onWheel: saver.dismissed()
            }
        }
    }
}
