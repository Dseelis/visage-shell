import QtQuick
import qs.core.theme

Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1
    property bool playing: false
    property bool interactive: true
    property real waveAmplitude: 3.2
    property real waveLength: 26

    signal moved(real value)
    signal seekFinished(real value)

    readonly property real _span: Math.max(0.0001, to - from)
    readonly property real _progress: Math.max(0, Math.min(1, ((dragging ? dragValue : value) - from) / _span))

    property bool dragging: false
    property real dragValue: value
    property real phase: 0

    implicitHeight: 22
    implicitWidth: 200

    Behavior on waveAmplitude {
        enabled: !Theme.reducedMotion
        NumberAnimation { duration: Theme.duration.normal; easing.type: Theme.easing }
    }

    Timer {
        interval: 33
        running: root.playing && root.visible && !Theme.reducedMotion
        repeat: true
        onTriggered: {
            root.phase = (root.phase + 0.14) % (Math.PI * 2);
            canvas.requestPaint();
        }
    }

    on_ProgressChanged: canvas.requestPaint()
    onPlayingChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
    Component.onCompleted: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();

            const w = width;
            const h = height;
            const cy = h / 2;
            const pad = 4;
            const usable = Math.max(1, w - pad * 2);
            const splitX = pad + usable * root._progress;
            const amp = root.playing ? root.waveAmplitude : 0.0;
            const gap = 5;

            // Непроигранная часть (прямая тонкая линия)
            const restStart = Math.min(w - pad, splitX + gap);
            if (restStart < w - pad) {
                ctx.beginPath();
                ctx.moveTo(restStart, cy);
                ctx.lineTo(w - pad, cy);
                ctx.strokeStyle = Theme.borderStrong;
                ctx.lineWidth = 3.5;
                ctx.lineCap = "round";
                ctx.stroke();
            }

            // Проигранная часть (волна)
            if (splitX > pad) {
                ctx.beginPath();
                const step = 2;
                const endX = Math.max(pad, splitX - gap * 0.6);
                for (let x = pad; x <= endX; x += step) {
                    const dist = x - pad;
                    const y = cy + Math.sin((dist / root.waveLength) * Math.PI * 2 - root.phase) * amp;
                    if (x === pad)
                        ctx.moveTo(x, y);
                    else
                        ctx.lineTo(x, y);
                }
                const lastY = cy + Math.sin(((endX - pad) / root.waveLength) * Math.PI * 2 - root.phase) * amp;
                ctx.lineTo(endX, lastY);
                ctx.strokeStyle = Theme.accent;
                ctx.lineWidth = 3.5;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";
                ctx.stroke();
            }

            // Ползунок (M3 vertical pill thumb)
            const thumbW = 4;
            const thumbH = root.dragging ? 18 : 14;
            const tx = splitX - thumbW / 2;
            const ty = cy - thumbH / 2;
            const r = thumbW / 2;
            ctx.beginPath();
            ctx.roundedRect(tx, ty, thumbW, thumbH, r, r);
            ctx.fillStyle = Theme.accent;
            ctx.fill();
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

        function valueAtX(mx) {
            const pad = 4;
            const usable = Math.max(1, width - pad * 2);
            const ratio = Math.max(0, Math.min(1, (mx - pad) / usable));
            return root.from + ratio * root._span;
        }

        onPressed: mouse => {
            root.dragging = true;
            root.dragValue = valueAtX(mouse.x);
            root.moved(root.dragValue);
        }
        onPositionChanged: mouse => {
            if (!root.dragging)
                return;
            root.dragValue = valueAtX(mouse.x);
            root.moved(root.dragValue);
        }
        onReleased: mouse => {
            if (!root.dragging)
                return;
            const v = valueAtX(mouse.x);
            root.dragValue = v;
            root.dragging = false;
            root.seekFinished(v);
        }
        onCanceled: root.dragging = false
    }
}
