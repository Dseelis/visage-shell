import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.components
import qs.core.config
import qs.core.theme
import "../../../core/config/BarLayout.js" as LayoutModel

Item {
    id: root
    implicitHeight: content.implicitHeight

    readonly property var lanes: LayoutModel.arrange(Config.barItems, id => Config.barZone(id))
    readonly property var definitions: [
        { key: "left", label: "Слева" }, { key: "center", label: "По центру" },
        { key: "right", label: "Справа" }, { key: "hidden", label: "Скрытые виджеты" }
    ]
    property string selected: ""
    property string dragged: ""
    property var destination: null
    property point pointer: Qt.point(0, 0)
    readonly property string selectedZone: LayoutModel.zones.find(zone => lanes[zone].includes(selected)) ?? "hidden"
    readonly property int selectedIndex: lanes[selectedZone].indexOf(selected)

    function step(direction) {
        const lane = lanes[selectedZone];
        const before = direction < 0 ? lane[selectedIndex - 1] : lane[selectedIndex + 2];
        transfer(selected, selectedZone, before ?? null);
    }

    function transfer(item, zone, before) {
        const updated = LayoutModel.move(lanes, item, zone, before);
        if (updated)
            Config.setBarLayout(updated);
    }

    function track(point) {
        pointer = point;
        destination = null;
        for (let i = 0; i < lanesRepeater.count; ++i) {
            const lane = lanesRepeater.itemAt(i);
            const local = lane.mapFromItem(root, point.x, point.y);
            if (local.x >= 0 && local.x <= lane.width && local.y >= 0 && local.y <= lane.height) {
                destination = {zone: lane.modelData.key, before: lane.insertion(point)};
                return;
            }
        }
    }

    function finish() {
        if (dragged && destination)
            transfer(dragged, destination.zone, destination.before);
        dragged = "";
        destination = null;
    }

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: Theme.spacing.sm

        SettingText {
            text: Language.text("Редактор панели")
            font.family: Theme.headingFamily
            font.pixelSize: Theme.fontSize.xl
            color: Theme.textPrimary
        }
        SettingText { text: Language.text("Перетащите виджет в нужную секцию или в список скрытых.") }

        Repeater {
            id: lanesRepeater
            model: root.definitions

            Rectangle {
                id: lane
                required property var modelData
                readonly property var entries: root.lanes[modelData.key]
                readonly property bool targeted: root.destination?.zone === modelData.key
                Layout.fillWidth: true
                implicitHeight: laneContents.implicitHeight + 18
                color: targeted ? Theme.accentContainer : Theme.surfaceVariant
                radius: Theme.radius.lg
                border.width: targeted ? 2 : Theme.borderWidth
                border.color: targeted ? Theme.primary : Theme.borderSubtle

                function insertion(point) {
                    for (let i = 0; i < items.count; ++i) {
                        const item = items.itemAt(i);
                        if (item.modelData === root.dragged)
                            continue;
                        const click = item.mapFromItem(root, point.x, point.y);
                        if (click.y < item.height && (click.y < 0 || click.x < item.width / 2))
                            return item.modelData;
                    }
                    return null;
                }

                ColumnLayout {
                    id: laneContents
                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: 9 }
                    spacing: Theme.spacing.xs

                    SettingText {
                        text: Language.text(lane.modelData.label)
                        color: lane.targeted ? Theme.onAccentContainer : Theme.textSecondary
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize.xs
                    }

                    Flow {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.max(32, implicitHeight)
                        spacing: 5

                        Repeater {
                            id: items
                            model: lane.entries
                            delegate: Rectangle {
                                id: chip
                                required property string modelData
                                readonly property var entry: LayoutModel.describe(modelData)
                                width: chipContent.implicitWidth + 20
                                height: 31
                                radius: height / 2
                                opacity: root.dragged === modelData ? 0.35 : 1
                                color: root.selected === modelData ? Theme.accentContainer : Theme.surface
                                border.width: Theme.borderWidth
                                border.color: root.destination?.before === modelData ? Theme.primary : Theme.border
                                Accessible.name: chipText.text

                                Row {
                                    id: chipContent
                                    anchors.centerIn: parent
                                    spacing: 6

                                    ShellIcon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        name: chip.entry.icon
                                        size: 14
                                        color: chipText.color
                                    }
                                    Text {
                                        id: chipText
                                        anchors.verticalCenter: parent.verticalCenter
                                        textFormat: Text.PlainText
                                        text: Language.text(chip.entry.title)
                                        color: root.selected === chip.modelData ? Theme.onAccentContainer : Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize.sm
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    preventStealing: true
                                    cursorShape: root.dragged === chip.modelData ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                    property point origin

                                    onPressed: mouse => {
                                        origin = mapToItem(root, mouse.x, mouse.y);
                                        root.selected = chip.modelData;
                                    }
                                    onPositionChanged: mouse => {
                                        if (!(pressedButtons & Qt.LeftButton))
                                            return;
                                        const point = mapToItem(root, mouse.x, mouse.y);
                                        if (!root.dragged && Math.abs(point.x - origin.x) + Math.abs(point.y - origin.y) > 7)
                                            root.dragged = chip.modelData;
                                        if (root.dragged)
                                            root.track(point);
                                    }
                                    onReleased: mouse => {
                                        if (root.dragged) {
                                            root.track(mapToItem(root, mouse.x, mouse.y));
                                            root.finish();
                                        } else if (mouse.button === Qt.RightButton) {
                                            root.transfer(chip.modelData, lane.modelData.key === "hidden" ? "right" : "hidden", null);
                                        }
                                    }
                                    onCanceled: {
                                        root.dragged = "";
                                        root.destination = null;
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: !!root.selected
            SettingText { text: Language.text(LayoutModel.describe(root.selected).title) }
            SettingButton {
                symbol: "back"
                quiet: true
                visible: root.selectedZone !== "hidden"
                enabled: root.selectedIndex > 0
                Accessible.name: Language.text("Сдвинуть влево")
                onClicked: root.step(-1)
            }
            SettingButton {
                symbol: "forward"
                quiet: true
                visible: root.selectedZone !== "hidden"
                enabled: root.selectedIndex < root.lanes[root.selectedZone].length - 1
                Accessible.name: Language.text("Сдвинуть вправо")
                onClicked: root.step(1)
            }
            VisageComboBox {
                id: place
                model: root.definitions.filter(entry => root.selected !== "date" || entry.key !== "hidden")
                    .map(entry => ({key: entry.key, label: Language.text(entry.label)}))
                textRole: "label"
                currentIndex: model.findIndex(entry => root.lanes[entry.key].includes(root.selected))
                onActivated: index => root.transfer(root.selected, model[index].key, null)
            }
        }
    }

    Rectangle {
        x: root.pointer.x + 10
        y: root.pointer.y - height - 4
        z: 9
        visible: !!root.dragged
        width: ghost.implicitWidth + 18
        height: 30
        radius: Theme.radius.sm
        color: Theme.accentContainer
        border.color: Theme.primary
        Text {
            id: ghost
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: Language.text(LayoutModel.describe(root.dragged).title)
            color: Theme.onAccentContainer
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize.sm
        }
    }
}
