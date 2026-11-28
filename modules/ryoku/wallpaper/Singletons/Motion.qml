pragma Singleton
import QtQuick
import qs.core.theme

QtObject {
    readonly property bool reduce: !Theme.fullMotion
    readonly property int wallpaperFade: reduce ? 0 : 200
}
