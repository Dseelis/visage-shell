import QtQuick
import qs.core.theme

Canvas {
    id: root
    required property var samples
    property color ink: Theme.primary
    implicitHeight: 23

    onSamplesChanged: requestPaint()
    onInkChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        if (samples.length < 2)
            return;
        ctx.beginPath();
        const stride = width / 29;
        const offset = width - (samples.length - 1) * stride;
        for (let index = 0; index < samples.length; ++index) {
            const x = offset + index * stride;
            const y = height - 2 - samples[index] / 100 * (height - 4);
            if (index === 0)
                ctx.moveTo(x, y);
            else
                ctx.lineTo(x, y);
        }
        ctx.strokeStyle = ink;
        ctx.lineWidth = 1.3;
        ctx.stroke();
    }
}
