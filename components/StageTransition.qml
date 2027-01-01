import QtQuick
import qs.core.theme

Item {
    id: root
    property Component page
    readonly property Item item: content.item

    property real progress: 1
    onPageChanged: {
        enter.stop();
        progress = Theme.reducedMotion ? 1 : 0;
        enter.start();
    }

    NumberAnimation { id: enter; target: root; property: "progress"; to: 1; duration: Theme.duration.normal; easing.type: Theme.easing }

    Loader {
        id: content
        anchors.fill: parent
        sourceComponent: root.page
        opacity: root.progress
        scale: Theme.fullMotion ? 0.97 + root.progress * 0.03 : 1
    }
}
