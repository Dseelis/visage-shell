pragma Singleton
import QtQuick
import qs.core.config as Visage

QtObject {
    readonly property var formatLoc: Qt.locale(Visage.Language.code)
}
