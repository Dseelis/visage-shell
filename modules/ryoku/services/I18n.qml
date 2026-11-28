pragma Singleton
import QtQuick
import qs.core.config

QtObject {
    function tr(text) { return Language.text(text); }
}
