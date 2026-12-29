import QtQuick
import qs.core.theme

QtObject {
    id: root

    property bool active: false
    property int duration: Theme.duration.normal
    property real progress: 1
    property bool ready: false

    function reveal() {
        animation.stop();
        progress = 1;
        if (active && duration > 0) {
            progress = 0;
            animation.start();
        }
    }

    onActiveChanged: { if (ready) reveal(); }
    onDurationChanged: {
        if (ready && duration === 0) {
            animation.stop();
            progress = 1;
        }
    }
    Component.onCompleted: { ready = true; reveal(); }

    property NumberAnimation animation: NumberAnimation {
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: root.duration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.expressiveBezier
    }
}
