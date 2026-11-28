pragma Singleton
import QtQuick
import qs.core.services

QtObject {
    readonly property real cpu: (SystemVitals.latest?.cpu ?? 0) / 100
    readonly property var cpuHistory: SystemVitals.cpuHistory.map(value => value / 100)
    readonly property real memUsedGiB: SystemVitals.latest?.memoryGiB ?? 0
    readonly property real tempC: SystemVitals.latest?.cpuTemp ?? 0
    function setActive(owner, enabled) { SystemVitals.watch(owner, enabled); }
}
