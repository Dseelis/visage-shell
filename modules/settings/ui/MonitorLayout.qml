import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme

ColumnLayout {
    id: root

    required property var outputs
    required property bool editable
    signal previewRequested(string positions)

    readonly property var displays: outputs.filter(output => output.logical)
    property var draft: ({})
    readonly property bool dirty: Object.keys(draft).length > 0

    visible: displays.length >= 2
    onOutputsChanged: draft = ({})

    function position(output) {
        return draft[output.name] ?? [output.logical.x, output.logical.y];
    }

    function place(output, x, y) {
        const w = output.logical.width;
        const h = output.logical.height;
        const other = displays.filter(screen => screen.name !== output.name).map(screen => {
            const [left, top] = position(screen);
            return {left, top, right: left + screen.logical.width, bottom: top + screen.logical.height};
        });
        let best = null;
        let distance = Infinity;
        function consider(left, top) {
            left = Math.round(left);
            top = Math.round(top);
            if (Math.abs(left) > 20000 || Math.abs(top) > 20000
                || other.some(screen => left < screen.right && left + w > screen.left
                    && top < screen.bottom && top + h > screen.top))
                return;
            const score = (left - x) ** 2 + (top - y) ** 2;
            if (score < distance) {
                best = [left, top];
                distance = score;
            }
        }

        for (const screen of other) {
            // Keep a shared edge so the pointer can cross between the screens.
            const minX = screen.left - w + 1;
            const maxX = screen.right - 1;
            const minY = screen.top - h + 1;
            const maxY = screen.bottom - 1;
            const alignedX = Math.max(minX, Math.min(x, maxX));
            const alignedY = Math.max(minY, Math.min(y, maxY));
            for (const top of [alignedY, screen.top, screen.bottom - h]) {
                consider(screen.left - w, top);
                consider(screen.right, top);
            }
            for (const left of [alignedX, screen.left, screen.right - w]) {
                consider(left, screen.top - h);
                consider(left, screen.bottom);
            }
        }

        if (best) {
            const next = Object.assign({}, draft);
            if (best[0] === output.logical.x && best[1] === output.logical.y)
                delete next[output.name];
            else
                next[output.name] = best;
            draft = next;
        }
    }

    SettingText {
        text: Language.text("Перетащите мониторы, чтобы изменить их расположение.")
    }

    Rectangle {
        id: diagram
        Layout.fillWidth: true
        Layout.preferredHeight: 250
        radius: Theme.radius.md
        color: Theme.surfaceVariant
        clip: true

        readonly property var bounds: {
            if (!root.displays.length)
                return {x: 0, y: 0, width: 1, height: 1};
            const positions = root.displays.map(screen => root.position(screen));
            const x = Math.min(...positions.map(point => point[0]));
            const y = Math.min(...positions.map(point => point[1]));
            return {
                x, y,
                width: Math.max(...positions.map((point, i) => point[0] + root.displays[i].logical.width)) - x,
                height: Math.max(...positions.map((point, i) => point[1] + root.displays[i].logical.height)) - y
            };
        }
        readonly property real factor: Math.max(0.0001,
            Math.min((width - 48) / bounds.width, (height - 48) / bounds.height))
        readonly property real offsetX: (width - bounds.width * factor) / 2 - bounds.x * factor
        readonly property real offsetY: (height - bounds.height * factor) / 2 - bounds.y * factor

        Repeater {
            model: root.displays
            Rectangle {
                id: tile
                required property var modelData
                readonly property var origin: root.position(modelData)
                readonly property bool primary: Config.appearance.get("monitors.primary", "") === modelData.name
                property real dragX: 0
                property real dragY: 0
                x: diagram.offsetX + origin[0] * diagram.factor + dragX
                y: diagram.offsetY + origin[1] * diagram.factor + dragY
                width: modelData.logical.width * diagram.factor
                height: modelData.logical.height * diagram.factor
                radius: Math.min(6, width / 4, height / 4)
                color: pointer.pressed || primary ? Theme.accentContainer : Theme.surfaceElevated
                border.color: pointer.pressed || primary ? Theme.primary : Theme.borderStrong
                border.width: pointer.pressed ? 2 : 1
                z: pointer.pressed ? 1 : 0
                Accessible.name: modelData.name

                Text {
                    anchors.centerIn: parent
                    width: Math.max(0, parent.width - 8)
                    text: tile.modelData.name
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                }

                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    enabled: root.editable
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property point start

                    onPressed: mouse => start = mapToItem(diagram, mouse.x, mouse.y)
                    onPositionChanged: mouse => {
                        const point = mapToItem(diagram, mouse.x, mouse.y);
                        tile.dragX = point.x - start.x;
                        tile.dragY = point.y - start.y;
                    }
                    onReleased: {
                        if (Math.hypot(tile.dragX, tile.dragY) >= 4)
                            root.place(tile.modelData, tile.origin[0] + tile.dragX / diagram.factor,
                                tile.origin[1] + tile.dragY / diagram.factor);
                        tile.dragX = tile.dragY = 0;
                    }
                    onCanceled: tile.dragX = tile.dragY = 0
                }
            }
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignRight
        visible: root.dirty

        SettingButton {
            text: Language.text("Отмена")
            enabled: root.editable
            onClicked: root.draft = ({})
        }
        SettingButton {
            text: Language.text("Применить")
            enabled: root.editable
            filled: true
            onClicked: {
                const positions = {};
                for (const screen of root.displays)
                    positions[screen.name] = root.position(screen);
                root.previewRequested(JSON.stringify(positions));
            }
        }
    }
}
