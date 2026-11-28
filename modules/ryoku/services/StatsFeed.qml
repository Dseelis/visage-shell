pragma Singleton
import QtQuick
import qs.core.services

QtObject {
    readonly property var sample: SystemVitals.latest
    readonly property var gpuPct: sample?.gpuPercent ?? null
    readonly property var gpuPowerW: sample?.gpuPower ?? null
    readonly property var gpuTempC: sample?.gpuTemp ?? null
    readonly property var fanRpm: sample?.fanRpm ?? null
    readonly property real downBps: sample?.down ?? 0
    readonly property real upBps: sample?.up ?? 0
    readonly property real diskUsedGiB: sample?.diskUsedGiB ?? 0
    readonly property real diskTotalGiB: sample?.diskTotalGiB ?? 0
    readonly property var netDownHist: SystemVitals.networkDownHistory
    readonly property var netUpHist: SystemVitals.networkUpHistory
    function setActive(owner, enabled) {
        // StatsWidget also subscribes through Sysinfo, which owns the shared poller.
    }
}
