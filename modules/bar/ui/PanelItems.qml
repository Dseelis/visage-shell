import QtQuick
import QtQuick.Layouts
import qs.core.theme

RowLayout {
    id: root
    required property var items
    required property var components
    property bool stretchTitle: false
    spacing: Theme.spacing.sm

    Repeater {
        model: root.items
        Loader {
            required property string modelData
            Layout.fillWidth: root.stretchTitle && modelData === "windowTitle"
            Layout.alignment: Qt.AlignVCenter
            visible: !["tray", "media", "lyrics"].includes(modelData) || (item !== null && item.hasItems)
            sourceComponent: root.components[modelData] || null
        }
    }
}
