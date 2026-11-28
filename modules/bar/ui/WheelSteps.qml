import QtQuick

WheelHandler {
    id: root

    target: null
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    acceptedModifiers: Qt.NoModifier
    activeTimeout: 0.25

    property real remainder: 0
    signal stepped(int steps)

    onActiveChanged: {
        if (!active)
            remainder = 0;
    }

    onWheel: event => {
        const delta = event.angleDelta.y || event.pixelDelta.y * 3;
        if (!delta)
            return;
        if (remainder && Math.sign(delta) !== Math.sign(remainder))
            remainder = 0;
        remainder += delta;
        const steps = Math.trunc(remainder / 120);
        if (steps) {
            remainder -= steps * 120;
            stepped(steps);
        }
    }
}
