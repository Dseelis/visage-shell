pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.components
import qs.core.config
import qs.core.theme
import "../desktop/Singletons" as Widgets
import "EditGeometry.js" as Geometry

FocusScope {
    id: root

    required property string monitor
    required property Item canvas
    required property Item widgetLayer
    property bool open: false
    property bool suppressFocus: false
    property bool catalogOpen: true
    property bool snap: true
    property string selected: ""
    property string inspected: ""
    property string dragged: ""
    property Item moving: null
    property point pointer: Qt.point(0, 0)
    property var undoStack: []
    property var redoStack: []
    property var initialPlacements: null

    signal settingsRequested(string page)

    signal closeRequested()

    readonly property var labels: ({
        clock: ["Часы", "clock"],
        calendar: ["Календарь", "overview"],
        stats: ["Состояние системы", "system"],
        notes: ["Заметки", "clipboard"],
        dayprogress: ["Ход дня", "sun"],
        shape: ["Фигура", "appearance"],
        ailimits: ["AI Лимиты", "applications"]
    })
    readonly property var geometry: Geometry.viewportGeometry({
        screenWidth: width, screenHeight: height, drawerWidth: Math.min(310, Math.floor(width * 0.39)),
        margin: 20, edgeMargin: 16, chromeThickness: 58, footerThickness: width >= 620 ? 42 : 0
    })
    property real progress: open ? 1 : 0
    property real drawerProgress: open && catalogOpen ? 1 : 0
    readonly property var transformValues: Geometry.atProgress(geometry, progress, Geometry.drawerTravel(geometry) * drawerProgress)
    readonly property var card: Geometry.cardRect(geometry, progress, width, height, Geometry.drawerTravel(geometry) * drawerProgress)
    readonly property var drawer: Geometry.drawerRect(geometry, progress, drawerProgress, width, height)
    readonly property bool showing: open || progress > 0

    visible: showing
    focus: open && !suppressFocus

    Behavior on progress { NumberAnimation { duration: Theme.duration.slow; easing.type: Easing.OutCubic } }
    Behavior on drawerProgress { NumberAnimation { duration: Theme.duration.normal; easing.type: Easing.OutCubic } }

    onOpenChanged: {
        if (open) {
            initialPlacements = Widgets.Config.values[monitor] ?? null;
            catalogOpen = true;
            selected = "";
            inspected = "";
            undoStack = [];
            redoStack = [];
            Qt.callLater(() => { if (root.open && !root.suppressFocus) root.forceActiveFocus(); });
        } else {
            dragged = "";
            moving = null;
        }
    }
    onSuppressFocusChanged: if (open && !suppressFocus) forceActiveFocus()

    function cancel() {
        if ((Widgets.Config.values[monitor] ?? null) !== initialPlacements)
            Widgets.Config.replaceMonitorPlacements(monitor, initialPlacements);
        closeRequested();
    }

    function label(id) {
        return Language.text(labels[id]?.[0] ?? id);
    }

    function remember(id, before) {
        const after = Widgets.Config.placement(monitor, id);
        if (JSON.stringify(before) === JSON.stringify(after))
            return;
        undoStack = undoStack.slice(-49).concat({id: id, before: before, after: after});
        redoStack = [];
    }

    function change(id, fields) {
        const before = Widgets.Config.placement(monitor, id);
        const patch = {};
        for (const field of Object.keys(fields))
            patch[id + field] = fields[field];
        Widgets.Config.setManyFor(monitor, patch);
        remember(id, before);
    }

    function history(redo) {
        const source = redo ? redoStack : undoStack;
        const entry = source[source.length - 1];
        if (!entry)
            return;
        Widgets.Config.replacePlacement(monitor, entry.id, redo ? entry.after : entry.before);
        if (redo) {
            redoStack = source.slice(0, -1);
            undoStack = undoStack.concat(entry);
        } else {
            undoStack = source.slice(0, -1);
            redoStack = redoStack.concat(entry);
        }
        if (!Widgets.Config.get(selected + "Enabled", monitor)) {
            selected = "";
            inspected = "";
        }
    }

    function select(id) {
        if (id !== selected)
            inspected = "";
        selected = id;
        if (open && !suppressFocus)
            forceActiveFocus();
    }

    function inspect(id) {
        select(id);
        inspected = id;
        catalogOpen = true;
    }

    function add(id) {
        if (!Widgets.Config.get(id + "Enabled", monitor))
            change(id, {Enabled: true});
        select(id);
        forceActiveFocus();
    }

    function remove(id) {
        change(id, {Enabled: false});
        if (selected === id)
            select("");
    }

    function drop(id, point) {
        if (point.x < card.x || point.x >= card.x + card.width
                || point.y < card.y || point.y >= card.y + card.height)
            return;
        const position = canvas.mapFromItem(root, point.x, point.y);
        const x = snap ? Math.round(position.x / 32) * 32 : Math.round(position.x);
        const y = snap ? Math.round(position.y / 32) * 32 : Math.round(position.y);
        change(id, {Enabled: true, Anchor: "free", X: x, Y: y});
        select(id);
        forceActiveFocus();
    }

    Keys.onPressed: event => {
        if (!root.open || root.suppressFocus || root.inspected || chrome.item?.searchFocused)
            return;
        const slot = root.widgetLayer.slotFor(root.selected);
        if (!slot || !slot.visible || slot.locked)
            return;
        const step = root.snap && !(event.modifiers & Qt.AltModifier) ? slot.gridSize : 1;
        const dx = event.key === Qt.Key_Left ? -step : event.key === Qt.Key_Right ? step : 0;
        const dy = event.key === Qt.Key_Up ? -step : event.key === Qt.Key_Down ? step : 0;
        if (!dx && !dy)
            return;
        const x = Math.round(slot.clampX(slot.x + dx));
        const y = Math.round(slot.clampY(slot.y + dy));
        if (x !== Math.round(slot.x) || y !== Math.round(slot.y))
            root.change(root.selected, {Anchor: "free", X: x, Y: y});
        event.accepted = true;
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.open && !root.suppressFocus
        onActivated: {
            if (root.inspected)
                root.inspected = "";
            else
                root.cancel();
        }
    }
    Shortcut {
        sequences: [StandardKey.Undo]
        enabled: root.open && !root.suppressFocus && !chrome.item?.searchFocused
        onActivated: root.history(false)
    }
    Shortcut {
        sequences: [StandardKey.Redo]
        enabled: root.open && !root.suppressFocus && !chrome.item?.searchFocused
        onActivated: root.history(true)
    }
    Shortcut {
        sequence: "Delete"
        enabled: root.open && !root.suppressFocus && !!root.selected && !chrome.item?.searchFocused
        onActivated: root.remove(root.selected)
    }

    Loader {
        id: chrome
        anchors.fill: parent
        active: root.showing
        sourceComponent: Item {
            readonly property bool searchFocused: search.activeFocus

            Rectangle {
                x: root.card.x; y: root.card.y
                width: root.card.width; height: root.card.height
                color: "transparent"
                border.width: 1
                border.color: Theme.borderStrong
                opacity: root.progress
            }

            Column {
                x: 20
                y: 14
                opacity: root.progress
                visible: root.width >= 820
                width: Math.max(1, toolbar.x - x - 12)
                spacing: 4
                Text {
                    text: Language.text("Редактор рабочего стола")
                    color: Theme.textPrimary
                    font.family: Theme.headingFamily
                    font.pixelSize: Theme.fontSize.xxl
                    font.weight: Font.DemiBold
                }
                Text {
                    width: parent.width
                    text: Language.text("Перетащите виджет, потяните за угол или сдвиньте стрелками.")
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                    elide: Text.ElideRight
                }
            }

            ShellSurface {
                id: toolbar
                width: Math.min(tools.implicitWidth + 12, parent.width - 24)
                height: tools.implicitHeight + 8
                x: parent.width - width - 16
                y: 12 - height * (1 - root.progress)
                opacity: root.progress
                radius: Theme.radius.full

                RowLayout {
                    id: tools
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 3

                    TonalButton {
                        symbol: "overview"
                        text: root.width > 740 ? Language.text("Виджеты") : ""
                        Accessible.name: Language.text("Виджеты")
                        selected: root.catalogOpen
                        quiet: true
                        onClicked: root.catalogOpen = !root.catalogOpen
                    }
                    TonalButton {
                        text: "↶"; quiet: true
                        Accessible.name: Language.text("Отменить")
                        enabled: root.undoStack.length > 0
                        onClicked: root.history(false)
                    }
                    TonalButton {
                        text: "↷"; quiet: true
                        Accessible.name: Language.text("Повторить действие")
                        enabled: root.redoStack.length > 0
                        onClicked: root.history(true)
                    }
                    TonalButton {
                        symbol: "pin"; quiet: true
                        text: root.width > 740 ? Language.text("Сетка") : ""
                        Accessible.name: Language.text("Привязка к сетке")
                        selected: root.snap
                        onClicked: root.snap = !root.snap
                    }
                    TonalButton {
                        symbol: "close"
                        quiet: true
                        text: root.width > 680 ? Language.text("Отмена") : ""
                        Accessible.name: Language.text("Отмена")
                        onClicked: root.cancel()
                    }
                    TonalButton {
                        Layout.fillWidth: true
                        symbol: "check"
                        text: root.width > 520 ? Language.text("Готово") : ""
                        Accessible.name: Language.text("Готово")
                        filled: true
                        onClicked: root.closeRequested()
                    }
                }
            }

            ShellSurface {
                id: catalog
                x: root.drawer.x; y: root.drawer.y
                width: root.drawer.width; height: root.drawer.height
                visible: width > 1
                opacity: root.drawerProgress
                clip: true

                ColumnLayout {
                    width: Math.max(1, (root.geometry.drawer ?? 0) - 20)
                    height: Math.max(1, parent.height - 20)
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true

                        TonalButton {
                            symbol: "back"
                            quiet: true
                            visible: !!root.inspected
                            Accessible.name: Language.text("Назад")
                            onClicked: root.inspected = ""
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.inspected ? root.label(root.inspected) : Language.text("Виджеты")
                            font.family: Theme.headingFamily
                            font.pixelSize: Theme.fontSize.xxl
                            color: Theme.textPrimary
                            elide: Text.ElideRight
                        }
                        TonalButton {
                            symbol: "close"
                            quiet: true
                            Accessible.name: Language.text("Закрыть")
                            onClicked: root.catalogOpen = false
                        }
                    }

                    TextField {
                        id: search
                        Layout.fillWidth: true
                        visible: !root.inspected
                        placeholderText: Language.text("Поиск виджетов")
                        color: Theme.textPrimary
                        placeholderTextColor: Theme.textSecondary
                        selectByMouse: true
                        background: Rectangle {
                            color: Theme.surfaceVariant
                            radius: Theme.radius.md
                            border.color: search.activeFocus ? Theme.focusRing : Theme.borderSubtle
                        }
                    }

                    GridView {
                        id: entries
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: 120
                        visible: !root.inspected
                        clip: true
                        cellWidth: Math.floor(width / (width >= 260 ? 3 : width >= 160 ? 2 : 1))
                        cellHeight: 80
                        model: Widgets.Config.types.filter(id => root.label(id).toLowerCase().includes(search.text.trim().toLowerCase()))
                        ScrollBar.vertical: ScrollBar {}

                        delegate: Item {
                            id: entry
                            required property string modelData
                            readonly property bool placed: !!Widgets.Config.get(modelData + "Enabled", root.monitor)
                            width: entries.cellWidth
                            height: entries.cellHeight

                            TonalButton {
                                id: addButton
                                anchors.fill: parent
                                anchors.margins: 3
                                selected: root.selected === entry.modelData
                                cornerRadius: Theme.radius.md
                                Accessible.name: root.label(entry.modelData)
                                onClicked: {
                                    if (entry.placed)
                                        root.inspect(entry.modelData);
                                    else
                                        root.add(entry.modelData);
                                }

                                contentItem: Column {
                                    spacing: 5
                                    ShellIcon {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        name: root.labels[entry.modelData]?.[1] ?? "overview"
                                        color: addButton.ink
                                    }
                                    Text {
                                        width: parent.width
                                        text: root.label(entry.modelData)
                                        color: addButton.ink
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize.xs
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                    }
                                }

                                DragHandler {
                                    target: null
                                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                    onCentroidChanged: if (active) {
                                        root.pointer = addButton.mapToItem(root, centroid.position.x, centroid.position.y);
                                    }
                                    onActiveChanged: {
                                        if (active) {
                                            root.pointer = addButton.mapToItem(root, centroid.position.x, centroid.position.y);
                                            root.dragged = entry.modelData;
                                        }
                                    }
                                    onGrabChanged: (transition, point) => {
                                        if (transition === PointerDevice.UngrabExclusive) {
                                            root.drop(entry.modelData, root.pointer);
                                            root.dragged = "";
                                        } else if (transition === PointerDevice.CancelGrabExclusive) {
                                            root.dragged = "";
                                        }
                                    }
                                }
                                }

                            TonalButton {
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 5
                                width: 20
                                height: 20
                                padding: 1
                                iconSize: 12
                                symbol: "close"
                                filled: true
                                visible: entry.placed
                                Accessible.name: Language.text("Убрать виджет")
                                onClicked: root.remove(entry.modelData)
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: entries.visible && entries.count === 0
                        text: Language.text("Ничего не найдено")
                        color: Theme.textSecondary
                    }

                    Loader {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        active: !!root.inspected
                        visible: active
                        sourceComponent: WidgetInspector {
                            monitor: root.monitor
                            widget: root.inspected
                            onChangeRequested: fields => root.change(root.inspected, fields)
                            onRemoveRequested: root.remove(root.inspected)
                        }
                    }
                }
            }

            RowLayout {
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.min(parent.height - height - 6, root.card.y + root.card.height + 8)
                visible: root.width >= 620 && root.card.y + root.card.height + height < parent.height - 8
                opacity: root.progress

                TonalButton {
                    symbol: "desktop"
                    text: Language.text("Рабочий стол")
                    selected: true
                    onClicked: root.catalogOpen = true
                }
                TonalButton {
                    symbol: "pin"
                    text: Language.text("Экран блокировки")
                    onClicked: root.settingsRequested("lock")
                }
                TonalButton {
                    symbol: "applications"
                    text: Language.text("Панель и трей")
                    onClicked: root.settingsRequested("panel")
                }
            }

            Rectangle {
                visible: !!root.dragged
                x: root.pointer.x + 10
                y: root.pointer.y + 10
                width: dragLabel.implicitWidth + 20
                height: 36
                radius: Theme.radius.lg
                color: Theme.accentContainer
                border.color: Theme.primary
                Text {
                    id: dragLabel
                    anchors.centerIn: parent
                    text: root.label(root.dragged)
                    color: Theme.onAccentContainer
                }
            }
        }
    }
}
