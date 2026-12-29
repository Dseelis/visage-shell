import QtQuick
import QtQuick.Layouts
import qs.core.theme

RowLayout {
    id: root
    required property var items
    required property var components
    property bool stretchTitle: false
    property bool showSeparators: false
    property int separatorHeight: 14
    spacing: Theme.spacing.sm

    function hasVisibleBefore(idx) {
        for (let i = 0; i < idx; i++) {
            const slot = slots.itemAt(i);
            if (slot && slot.itemVisible)
                return true;
        }
        return false;
    }

    Repeater {
        id: slots
        model: root.items
        RowLayout {
            id: slot
            required property string modelData
            required property int index
            readonly property bool itemVisible: !["tray", "media", "lyrics"].includes(modelData) || (loader.item !== null && loader.item.hasItems)
            Layout.fillWidth: root.stretchTitle && modelData === "windowTitle"
            Layout.alignment: Qt.AlignVCenter
            visible: itemVisible
            spacing: root.spacing

            Rectangle {
                visible: root.showSeparators && root.hasVisibleBefore(slot.index)
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 1
                implicitHeight: root.separatorHeight
                radius: 0.5
                color: Theme.borderStrong
                opacity: 0.65
            }

            Loader {
                id: loader
                Layout.fillWidth: root.stretchTitle && slot.modelData === "windowTitle"
                Layout.alignment: Qt.AlignVCenter
                sourceComponent: root.components[slot.modelData] || null
            }
        }
    }
}
