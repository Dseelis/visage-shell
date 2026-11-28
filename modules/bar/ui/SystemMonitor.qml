import QtQuick
import Quickshell
import qs.core.theme
import qs.core.utils

Text {
    id: root
    property var stats: null
    text: stats ? "RAM " + stats.memory + "%  ·  LA " + stats.load.toFixed(1) : "RAM —"
    color: Theme.textPrimary
    font.family: Theme.fontMono
    font.pixelSize: Theme.fontSize.sm
    Component.onCompleted: job.start(["metrics"])
    Timer {
        running: root.visible
        interval: 60000
        repeat: true
        onTriggered: job.start(["metrics"])
    }
    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => root.stats = result
    }
}
