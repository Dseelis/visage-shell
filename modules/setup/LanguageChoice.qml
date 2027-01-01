import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core.config

GridLayout {
    id: root
    columns: width >= 390 ? 3 : 1
    columnSpacing: 7
    rowSpacing: 7
    Repeater {
        model: [["ru", "Русский"], ["en", "English"], ["uk", "Українська"]]
        TonalButton {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 48
            text: modelData[1]
            selected: Language.code === modelData[0]
            filled: selected
            onClicked: Language.select(modelData[0])
        }
    }
}
