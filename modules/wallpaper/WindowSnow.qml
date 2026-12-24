import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core.config
import qs.core.compositor

Scope {
    id: root

    function barTopInset(screenName) {
        const hidden = Config.appearance.get("bar.hiddenMonitors", []).includes(screenName);
        const atBottom = Config.appearance.get("bar.side", "top") === "bottom";
        const autoHide = Config.appearance.get("bar.autoHide", false);
        if (hidden || atBottom || autoHide)
            return 0;
        const height = Number(Config.appearance.get("bar.height", 40));
        const margin = Config.appearance.get("bar.edgeFlow", false) ? 0 : Number(Config.appearance.get("bar.margin", 0));
        return Math.max(0, Math.round(height + margin));
    }

    readonly property var targets: {
        const result = [];
        const screens = Quickshell.screens;
        const workspaces = Compositor.workspaces;
        const windows = Compositor.windows;

        for (let s = 0; s < screens.length; s++) {
            const screen = screens[s];
            const ws = workspaces.find(w => w.output === screen.name && w.is_active);
            if (!ws)
                continue;

            const topInset = barTopInset(screen.name);
            const wsWindows = windows.filter(w => w.workspace_id === ws.id);

            // Floating windows have exact workspace-view coordinates from Niri.
            for (let i = 0; i < wsWindows.length; i++) {
                const win = wsWindows[i];
                const layout = win.layout;
                if (!win.is_floating || !layout || !layout.tile_pos_in_workspace_view)
                    continue;
                const pos = layout.tile_pos_in_workspace_view;
                const offset = layout.window_offset_in_tile || [0, 0];
                const size = layout.window_size || layout.tile_size || [0, 0];
                const w = Math.round(size[0]);
                if (w < 60)
                    continue;
                result.push({
                    winId: win.id,
                    screen: screen,
                    x: Math.round(pos[0] + offset[0]),
                    y: Math.round(topInset + pos[1] + offset[1]),
                    w: w
                });
            }

            // Niri doesn't expose horizontal scroll offset for tiled windows, so attach snow
            // to the active/focused tiled window on the workspace, centered to its reported width.
            const tiled = wsWindows.filter(w => !w.is_floating && w.layout);
            const activeTiled = tiled.find(w => w.id === ws.active_window_id)
                || tiled.find(w => w.is_focused);
            if (activeTiled && activeTiled.layout) {
                const layout = activeTiled.layout;
                const size = layout.window_size || layout.tile_size || [0, 0];
                const w = Math.min(screen.width - 8, Math.round(size[0]));
                if (w >= 60) {
                    let yOffset = 0;
                    const grid = layout.pos_in_scrolling_layout;
                    if (grid && grid.length === 2 && grid[1] > 1) {
                        for (let j = 0; j < tiled.length; j++) {
                            const other = tiled[j];
                            const og = other.layout?.pos_in_scrolling_layout;
                            if (og && og[0] === grid[0] && og[1] < grid[1])
                                yOffset += (other.layout.tile_size?.[1] || 0) + 8;
                        }
                    }
                    result.push({
                        winId: activeTiled.id,
                        screen: screen,
                        x: Math.round((screen.width - w) / 2),
                        y: Math.round(topInset + yOffset + (layout.window_offset_in_tile?.[1] || 0) + 8),
                        w: w
                    });
                }
            }
        }
        return result;
    }

    Variants {
        model: root.targets

        PanelWindow {
            id: cap

            required property var modelData
            screen: modelData.screen

            readonly property int capWidth: Math.max(40, modelData.w)
            readonly property int crestOffset: 10
            readonly property int maxSnowHeight: 14
            readonly property int colCount: Math.max(12, Math.min(48, Math.round(capWidth / 18)))

            property var columns: []
            property var cooldowns: []
            property var puffs: []
            property bool hasSnow: true
            property real lastMouseX: -1

            anchors {
                top: true
                left: true
            }
            margins {
                left: Math.max(0, modelData.x)
                top: Math.max(0, modelData.y - crestOffset)
            }
            implicitWidth: capWidth
            implicitHeight: 54
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "visage-window-snow"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            // Only intercept pointer input along the thin top snow strip when snow is present.
            mask: Region {
                x: 0
                y: 0
                width: cap.hasSnow ? cap.capWidth : 0
                height: cap.hasSnow ? 22 : 0
            }

            function initSnow() {
                const cols = [];
                const cds = [];
                for (let i = 0; i < colCount; i++) {
                    const t = colCount > 1 ? i / (colCount - 1) : 0.5;
                    const edge = Math.sin(t * Math.PI);
                    const mound = 0.7 + 0.3 * Math.sin(t * Math.PI * 3.1 + (modelData.winId % 7));
                    cols.push(Math.max(0.08, Math.min(0.65, edge * mound * 0.58)));
                    cds.push(0);
                }
                columns = cols;
                cooldowns = cds;
                updateHasSnow();
                snowCanvas.requestPaint();
            }

            function updateHasSnow() {
                let any = false;
                for (let i = 0; i < columns.length; i++) {
                    if (columns[i] > 0.12) {
                        any = true;
                        break;
                    }
                }
                hasSnow = any;
            }

            function brushAt(mx, speedX) {
                if (columns.length === 0)
                    return;
                const radius = 34;
                const next = columns.slice();
                const cds = cooldowns.slice();
                const step = capWidth / Math.max(1, next.length - 1);
                let removed = 0;

                for (let i = 0; i < next.length; i++) {
                    const cx = i * step;
                    const dist = Math.abs(cx - mx);
                    if (dist <= radius && next[i] > 0.02) {
                        const factor = 1 - dist / radius;
                        const delta = Math.min(next[i], factor * 0.75 + 0.18);
                        next[i] = Math.max(0, next[i] - delta);
                        cds[i] = 4; // wait ~4.8s before re-accumulating here
                        removed += delta;
                    }
                }

                if (removed > 0.01) {
                    columns = next;
                    cooldowns = cds;
                    updateHasSnow();

                    // Spawn soft falling snow puffs
                    const nextPuffs = puffs.slice();
                    const spawnCount = Math.min(6, Math.max(2, Math.round(removed * 2.5)));
                    const driftDir = Math.max(-1.6, Math.min(1.6, speedX * 0.08));
                    for (let p = 0; p < spawnCount && nextPuffs.length < 48; p++) {
                        nextPuffs.push({
                            x: mx + (Math.random() - 0.5) * 32,
                            y: crestOffset + Math.random() * 6,
                            vx: driftDir + (Math.random() - 0.5) * 1.4,
                            vy: 0.9 + Math.random() * 1.6,
                            size: 2.0 + Math.random() * 3.0,
                            life: 1.0
                        });
                    }
                    puffs = nextPuffs;
                    snowCanvas.requestPaint();
                }
            }

            Component.onCompleted: initSnow()
            onColCountChanged: initSnow()

            // Slowly accumulate snow along the window top edge.
            Timer {
                interval: 1200
                repeat: true
                running: cap.visible
                onTriggered: {
                    if (cap.columns.length === 0)
                        return;
                    const next = cap.columns.slice();
                    const cds = cap.cooldowns.slice();
                    let changed = false;
                    for (let i = 0; i < next.length; i++) {
                        if (cds[i] > 0) {
                            cds[i] -= 1;
                            continue;
                        }
                        if (next[i] < 1.0) {
                            const t = next.length > 1 ? i / (next.length - 1) : 0.5;
                            const targetMax = Math.max(0.25, Math.sin(t * Math.PI) * 1.0);
                            if (next[i] < targetMax) {
                                next[i] = Math.min(targetMax, next[i] + 0.025 + Math.random() * 0.025);
                                changed = true;
                            }
                        }
                    }
                    cap.cooldowns = cds;
                    if (changed) {
                        cap.columns = next;
                        cap.updateHasSnow();
                        snowCanvas.requestPaint();
                    }
                }
            }

            // Animate brushed-off snow puffs until they fade out.
            Timer {
                interval: 33
                repeat: true
                running: cap.puffs.length > 0
                onTriggered: {
                    const next = [];
                    for (let i = 0; i < cap.puffs.length; i++) {
                        const p = cap.puffs[i];
                        const life = p.life - 0.045;
                        if (life <= 0 || p.y > cap.height + 6)
                            continue;
                        next.push({
                            x: p.x + p.vx,
                            y: p.y + p.vy,
                            vx: p.vx * 0.96,
                            vy: p.vy + 0.14,
                            size: p.size,
                            life: life
                        });
                    }
                    cap.puffs = next;
                    snowCanvas.requestPaint();
                }
            }

            Canvas {
                id: snowCanvas
                anchors.fill: parent
                renderStrategy: Canvas.Cooperative

                onPaint: {
                    const ctx = getContext("2d");
                    const w = width;
                    const h = height;
                    ctx.clearRect(0, 0, w, h);

                    const cols = cap.columns;
                    const baseline = cap.crestOffset + 3;

                    if (cols.length >= 2) {
                        const step = w / (cols.length - 1);
                        let anyVisible = false;
                        for (let i = 0; i < cols.length; i++) {
                            if (cols[i] > 0.02) {
                                anyVisible = true;
                                break;
                            }
                        }

                        if (anyVisible) {
                            ctx.beginPath();
                            ctx.moveTo(0, baseline);
                            for (let i = 0; i < cols.length; i++) {
                                const px = i * step;
                                const py = baseline - cols[i] * cap.maxSnowHeight;
                                if (i === 0) {
                                    ctx.lineTo(px, py);
                                } else {
                                    const prevX = (i - 1) * step;
                                    const prevY = baseline - cols[i - 1] * cap.maxSnowHeight;
                                    const midX = (prevX + px) * 0.5;
                                    const midY = (prevY + py) * 0.5;
                                    ctx.quadraticCurveTo(prevX, prevY, midX, midY);
                                }
                            }
                            const lastX = (cols.length - 1) * step;
                            const lastY = baseline - cols[cols.length - 1] * cap.maxSnowHeight;
                            ctx.lineTo(lastX, lastY);
                            ctx.lineTo(w, baseline);
                            ctx.closePath();

                            const grad = ctx.createLinearGradient(0, baseline - cap.maxSnowHeight, 0, baseline + 2);
                            grad.addColorStop(0.0, "rgba(250, 253, 255, 0.94)");
                            grad.addColorStop(0.7, "rgba(232, 241, 252, 0.92)");
                            grad.addColorStop(1.0, "rgba(216, 230, 246, 0.85)");
                            ctx.fillStyle = grad;
                            ctx.fill();

                            // Crisp soft highlight along the snow crest
                            ctx.beginPath();
                            for (let i = 0; i < cols.length; i++) {
                                const px = i * step;
                                const py = baseline - cols[i] * cap.maxSnowHeight;
                                if (i === 0) {
                                    ctx.moveTo(px, py);
                                } else {
                                    const prevX = (i - 1) * step;
                                    const prevY = baseline - cols[i - 1] * cap.maxSnowHeight;
                                    ctx.quadraticCurveTo(prevX, prevY, (prevX + px) * 0.5, (prevY + py) * 0.5);
                                }
                            }
                            ctx.strokeStyle = "rgba(255, 255, 255, 0.88)";
                            ctx.lineWidth = 1.25;
                            ctx.stroke();
                        }
                    }

                    // Draw brushed-off falling snow puffs
                    for (let i = 0; i < cap.puffs.length; i++) {
                        const p = cap.puffs[i];
                        ctx.beginPath();
                        ctx.arc(p.x, p.y, p.size * 0.5, 0, Math.PI * 2);
                        ctx.fillStyle = "rgba(246, 250, 255, " + (p.life * 0.92).toFixed(2) + ")";
                        ctx.fill();
                    }
                }
            }

            MouseArea {
                x: 0
                y: 0
                width: parent.width
                height: 22
                hoverEnabled: true
                acceptedButtons: Qt.NoButton

                onPositionChanged: mouse => {
                    const speedX = cap.lastMouseX >= 0 ? (mouse.x - cap.lastMouseX) : 0;
                    cap.lastMouseX = mouse.x;
                    cap.brushAt(mouse.x, speedX);
                }
                onExited: cap.lastMouseX = -1
            }
        }
    }
}
