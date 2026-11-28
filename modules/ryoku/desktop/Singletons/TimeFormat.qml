pragma Singleton
import QtQuick
import qs.core.config as Visage

QtObject {
    function format(date) {
        return date.toLocaleTimeString(Qt.locale(Visage.Language.code), Config.clock24h ? "HH:mm" : "h:mm AP");
    }
}
