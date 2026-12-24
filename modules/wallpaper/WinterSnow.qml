import QtQuick
import qs.core.config

Item {
    id: root

    anchors.fill: parent
    clip: true

    readonly property int flakeCount: Math.max(10, Math.min(120, Math.round(Config.appearance.get("wallpaper.winterIntensity", 45))))
    readonly property bool driftEnabled: Boolean(Config.appearance.get("wallpaper.winterDrift", false))
    readonly property real driftHeight: Math.max(12, Math.min(80, Number(Config.appearance.get("wallpaper.winterDriftHeight", 28))))

    property real elapsed: 0

    function seeded(index, salt) {
        const x = Math.sin((index + 1) * 127.1 + salt * 311.7) * 43758.5453123;
        return x - Math.floor(x);
    }

    FrameAnimation {
        running: root.visible && root.width > 0 && root.height > 0
        onTriggered: {
            const dt = Math.min(frameTime, 0.1);
            root.elapsed += dt;
        }
    }

    Repeater {
        model: root.flakeCount

        Rectangle {
            required property int index

            readonly property real depth: root.seeded(index, 1)
            readonly property real flakeSize: 2.2 + depth * 4.2
            readonly property real speed: 18 + depth * 40
            readonly property real baseX: root.seeded(index, 2)
            readonly property real yOffset: root.seeded(index, 3)
            readonly property real swayAmp: 8 + root.seeded(index, 4) * 20
            readonly property real swayFreq: 0.35 + root.seeded(index, 5) * 0.7
            readonly property real phase: root.seeded(index, 6) * Math.PI * 2
            readonly property real travel: root.height + 24

            width: flakeSize
            height: flakeSize
            radius: flakeSize * 0.5
            antialiasing: true
            color: "#F4F8FF"
            opacity: 0.30 + depth * 0.58

            x: baseX * root.width + Math.sin(root.elapsed * swayFreq + phase) * swayAmp
            y: travel > 0 ? ((yOffset * travel + root.elapsed * speed) % travel) - 12 : -12
        }
    }

    Canvas {
        id: driftCanvas

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: Math.round(root.driftHeight * 1.9 + 18)
        visible: root.driftEnabled
        renderStrategy: Canvas.Cooperative

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: {
            if (visible)
                requestPaint();
        }

        Connections {
            target: root
            function onDriftHeightChanged() { driftCanvas.requestPaint(); }
            function onDriftEnabledChanged() {
                if (root.driftEnabled)
                    driftCanvas.requestPaint();
            }
        }

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            ctx.clearRect(0, 0, w, h);
            if (w <= 0 || h <= 0 || !root.driftEnabled)
                return;

            const base = root.driftHeight;
            const step = Math.max(8, Math.round(w / 96));

            function backY(x) {
                const t = x / Math.max(1, w);
                return h - (base * 0.92
                    + Math.sin(t * Math.PI * 2.2 + 0.9) * base * 0.24
                    + Math.sin(t * Math.PI * 5.0 + 2.1) * base * 0.14
                    + Math.cos(t * Math.PI * 8.3) * base * 0.06);
            }

            function frontY(x) {
                const t = x / Math.max(1, w);
                return h - (base * 0.68
                    + Math.sin(t * Math.PI * 2.6 + 2.4) * base * 0.22
                    + Math.sin(t * Math.PI * 6.1 + 0.5) * base * 0.12
                    + Math.cos(t * Math.PI * 10.4 + 1.2) * base * 0.05);
            }

            // Back translucent drift layer
            ctx.beginPath();
            ctx.moveTo(0, h);
            for (let x = 0; x <= w + step; x += step)
                ctx.lineTo(Math.min(w, x), backY(Math.min(w, x)));
            ctx.lineTo(w, h);
            ctx.closePath();

            const backGrad = ctx.createLinearGradient(0, h - base * 1.45, 0, h);
            backGrad.addColorStop(0.0, "rgba(222, 234, 250, 0.36)");
            backGrad.addColorStop(1.0, "rgba(202, 220, 244, 0.56)");
            ctx.fillStyle = backGrad;
            ctx.fill();

            // Front main drift layer
            ctx.beginPath();
            ctx.moveTo(0, h);
            for (let x = 0; x <= w + step; x += step)
                ctx.lineTo(Math.min(w, x), frontY(Math.min(w, x)));
            ctx.lineTo(w, h);
            ctx.closePath();

            const frontGrad = ctx.createLinearGradient(0, h - base * 1.15, 0, h);
            frontGrad.addColorStop(0.0, "rgba(248, 252, 255, 0.88)");
            frontGrad.addColorStop(0.55, "rgba(232, 241, 252, 0.92)");
            frontGrad.addColorStop(1.0, "rgba(218, 230, 246, 0.96)");
            ctx.fillStyle = frontGrad;
            ctx.fill();

            // Soft crest highlight
            ctx.beginPath();
            for (let x = 0; x <= w + step; x += step) {
                const px = Math.min(w, x);
                const py = frontY(px);
                if (x === 0)
                    ctx.moveTo(px, py);
                else
                    ctx.lineTo(px, py);
            }
            ctx.strokeStyle = "rgba(255, 255, 255, 0.82)";
            ctx.lineWidth = 1.5;
            ctx.stroke();
        }
    }
}
