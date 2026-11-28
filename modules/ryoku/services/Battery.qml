pragma Singleton
import QtQuick
import Quickshell.Services.UPower

QtObject {
    readonly property int pct: Math.round((UPower.displayDevice?.percentage ?? 0) * 100)
    readonly property real rateW: UPower.displayDevice?.changeRate ?? 0
}
