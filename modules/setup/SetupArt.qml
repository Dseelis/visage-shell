import QtQuick
import QtQuick.Effects
import Quickshell
import qs.components
import qs.core.config
import qs.core.theme

Rectangle {
    id: root
    required property string chapter
    required property string symbol
    property string wallpaper: Config.appearance.get("wallpaper.path", "")
    radius: Theme.heroRadius
    color: root.chapter === "network" || root.chapter === "displays"
        ? Qt.tint(Theme.surfaceContainer, Qt.rgba(Theme.secondary.r, Theme.secondary.g, Theme.secondary.b, 0.16))
        : root.chapter === "learn" || root.chapter === "finish"
            ? Qt.tint(Theme.surfaceContainer, Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.23))
            : Theme.primaryContainer
    clip: true
    Behavior on color { ColorAnimation { duration: Theme.duration.normal } }

    Image {
        id: backdrop
        anchors.fill: parent
        visible: root.chapter === "appearance" && status === Image.Ready && !Theme.backdropBlur
        source: root.chapter === "appearance" && root.wallpaper
            ? "file://" + root.wallpaper.split("/").map(encodeURIComponent).join("/") : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Math.max(480, width)
        asynchronous: true
        opacity: 0.68
    }
    MultiEffect {
        anchors.fill: backdrop
        visible: Theme.backdropBlur && backdrop.status === Image.Ready
        source: backdrop
        blurEnabled: visible
        blur: 0.8
        blurMax: 36
        opacity: 0.74
    }
    Image {
        anchors.centerIn: parent
        width: parent.width * 0.96
        height: parent.height * 0.86
        source: Quickshell.shellPath("assets/setup/visage/orbit.svg")
        fillMode: Image.PreserveAspectFit
        opacity: 0.56
    }
    Rectangle {
        id: badge
        anchors.centerIn: parent
        width: Math.max(64, Math.min(root.width, root.height) * 0.33)
        height: width
        radius: width * 0.36
        visible: root.chapter !== "welcome" && root.chapter !== "learn"
        color: Theme.surfaceContainer
        RevealMotion { id: completed; active: root.chapter === "finish" && Theme.fullMotion }
        scale: root.chapter === "finish" && Theme.fullMotion ? 0.75 + 0.25 * completed.progress : 1
        opacity: root.chapter === "finish" && Theme.fullMotion ? completed.progress : 1
        MaterialSymbol { anchors.centerIn: parent; name: root.symbol; size: Math.round(parent.width * 0.42); color: Theme.primary }
    }
    Image {
        id: mark
        visible: root.chapter === "welcome"
        anchors.centerIn: parent
        width: badge.width
        height: width
        source: Quickshell.shellPath("assets/setup/visage/mark.svg")
        scale: 1
        SequentialAnimation on scale {
            running: mark.visible && Theme.fullMotion
            NumberAnimation { from: 0.72; to: 1.04; duration: Theme.duration.slow; easing.type: Theme.easing }
            NumberAnimation { to: 1; duration: Theme.duration.fast; easing.type: Theme.easing }
        }
    }
    Item {
        id: demo
        anchors.centerIn: parent
        width: parent.width * 0.78
        height: parent.height * 0.48
        visible: root.chapter === "learn"
        property real offset: 0

        SequentialAnimation on offset {
            running: demo.visible && Theme.fullMotion
            loops: Animation.Infinite
            NumberAnimation { from: 0; to: 1; duration: 1550; easing.type: Easing.InOutCubic }
            PauseAnimation { duration: 900 }
            NumberAnimation { to: 0; duration: 1500; easing.type: Easing.InOutCubic }
            PauseAnimation { duration: 700 }
        }
        Repeater {
            model: 3
            Rectangle {
                required property int index
                x: demo.width * (0.08 + 0.34 * (index - demo.offset))
                y: demo.height * 0.10
                width: demo.width * 0.30
                height: demo.height * 0.8
                radius: Theme.radius.lg
                color: index === 1 ? Theme.primary : Theme.surfaceContainer
                border.color: Theme.outline
                Rectangle {
                    x: 10; y: 11; width: parent.width * 0.46; height: 4; radius: 2
                    color: index === 1 ? Theme.onPrimary : Theme.secondary
                }
            }
        }
    }
}
