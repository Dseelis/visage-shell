pragma Singleton
import QtQuick
import qs.core.theme as Visage

QtObject {
    readonly property bool blurDisabled: !Visage.Theme.fullMotion
    readonly property bool shadowsDisabled: !Visage.Theme.fullMotion
}
