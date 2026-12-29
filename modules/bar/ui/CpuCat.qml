import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core.config
import qs.core.services
import qs.core.theme

TonalButton {
    id: root

    required property bool atBottom
    readonly property bool popupOpen: popup.visible
    readonly property var load: SystemVitals.latest?.cpu ?? null
    readonly property int gait: load >= 90 ? 3 : load >= 50 ? 2 : load >= 25 ? 1 : 0
    property int frame: 0

    property int itemHeight: 28
    implicitWidth: Math.max(26, Math.round(itemHeight * 1.35))
    implicitHeight: itemHeight
    quiet: true
    selected: popupOpen
    Accessible.name: Language.text("Кот-индикатор ЦП")
    onClicked: popup.toggle()

    Component.onCompleted: SystemVitals.watch(root, visible)
    Component.onDestruction: SystemVitals.watch(root, false)
    onVisibleChanged: SystemVitals.watch(root, visible)
    onGaitChanged: {
        frame = 0;
        sprite.requestPaint();
    }

    Timer {
        // Sleeping uses the same clock for a slow breathing cycle.
        interval: [600, 220, 120, 65][root.gait]
        running: root.visible && Theme.fullMotion
        repeat: true
        onTriggered: root.frame = (root.frame + 1) % 4
        onRunningChanged: if (!running)
            root.frame = 0
    }
    onFrameChanged: sprite.requestPaint()

    contentItem: Item {
        Canvas {
            id: sprite
            anchors.centerIn: parent
            width: 32
            height: 22
            antialiasing: false
            transform: Scale {
                origin.x: sprite.width / 2
                origin.y: sprite.height / 2
                xScale: Math.max(0.6, Math.min(1.15, (root.itemHeight - 4) / 22))
                yScale: xScale
            }

            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                const fur = "#d98e5d";
                const shadow = "#9a543e";
                const cream = "#ffdaa7";
                const ink = "#332630";
                function rect(color, x, y, w, h) {
                    ctx.fillStyle = color;
                    ctx.fillRect(x, y, w, h);
                }

                if (!root.gait) {
                    const breath = root.frame === 1 || root.frame === 2 ? 1 : 0;
                    // Curled tail, body and tucked paws.
                    rect(shadow, 3, 15, 13, 3);
                    rect(ink, 5, 17, 23, 2);
                    rect(ink, 6, 12 - breath, 18, 6 + breath);
                    rect(fur, 7, 12 - breath, 16, 5 + breath);
                    rect(fur, 9, 11 - breath, 9, 3);
                    rect(shadow, 9, 16, 11, 1);
                    rect(ink, 20, 12, 9, 6);
                    rect(ink, 21, 10, 2, 3);
                    rect(ink, 26, 11, 2, 3);
                    rect(fur, 21, 12, 7, 5);
                    rect(cream, 25, 15, 4, 2);
                    rect(cream, 17, 17, 7, 1);
                    rect(ink, 24, 14, 3, 1);
                    return;
                }

                const fast = root.gait === 3;
                const step = root.frame;
                const rise = root.gait === 1 ? 0 : step % 2;
                const reach = root.gait === 1 ? [-2, 0, 2, 0] : fast ? [-5, -1, 5, 1] : [-3, -1, 3, 1];
                const legY = [18, 16, 18, 17];
                const tailY = (fast ? 9 : 6) - rise + (step % 2);
                const bodyY = 10 - rise;

                // Tail and far legs sit behind the striped body.
                rect(ink, 1, tailY, 6, 3);
                rect(shadow, 1, tailY + 1, 7, 1);
                rect(ink, 5, tailY + 1, 4, bodyY - tailY + 3);
                rect(shadow, 6, tailY + 2, 3, bodyY - tailY + 1);
                for (const [hip, phase] of [[11, (step + 2) % 4], [21, step]]) {
                    const foot = hip + reach[phase];
                    rect(shadow, Math.min(hip, foot), 14 - rise, Math.abs(foot - hip) + 2, 2);
                    rect(shadow, foot, 15 - rise, 2, legY[phase] - 14 + rise);
                }
                rect(ink, 7, bodyY + 1, 17, 6);
                rect(ink, 9, bodyY, 13, 8);
                rect(fur, 8, bodyY + 1, 15, 5);
                rect(cream, 13, bodyY + 5, 8, 2);
                rect(shadow, 10, bodyY + 1, 2, 3);
                rect(shadow, 14, bodyY + 1, 2, 2);
                for (const [hip, phase] of [[10, step], [20, (step + 2) % 4]]) {
                    const foot = hip + reach[phase];
                    rect(ink, Math.min(hip, foot), 15 - rise, Math.abs(foot - hip) + 2, 2);
                    rect(ink, foot, 16 - rise, 2, legY[phase] - 15 + rise);
                    rect(cream, foot, legY[phase], 3, 1);
                }

                const headY = (fast ? 8 : 6) - rise;
                rect(ink, 21, headY, 9, 8);
                rect(ink, 30, headY + 5, 1, 3);
                rect(ink, 21, headY - 3, 3, 4);
                rect(ink, 27, headY - 2, 2, 4);
                rect(fur, 22, headY - 2, 1, 3);
                rect(fur, 22, headY + 1, 7, 6);
                rect(cream, 26, headY + 5, 4, 2);
                rect(ink, 27, headY + 2, 1, 2);
                rect(ink, 30, headY + 5, 1, 1);
            }
        }
    }

    BarPopup {
        id: popup
        target: root
        atBottom: root.atBottom
        popupWidth: 210
        popupHeight: details.implicitHeight + 24
        animatedContent: surface

        Rectangle {
            id: surface
            anchors.fill: parent
            color: Theme.surface
            radius: Theme.radius.md
            border.color: Theme.border
            border.width: Theme.borderWidth

            RowLayout {
                id: details
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 12
                }

                Text {
                    Layout.fillWidth: true
                    text: Language.text("Загрузка ЦП")
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                }
                Text {
                    text: root.load === null ? "—" : root.load + "%"
                    color: Theme.textPrimary
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSize.md
                }
            }
        }
    }
}
