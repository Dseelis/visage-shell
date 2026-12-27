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
        margin: 16, edgeMargin: 12, chromeThickness: 42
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

    Shortcut {
        sequence: "Escape"
        enabled: root.open && !root.suppressFocus
        onActivated: {
            if (root.inspected)
                root.inspected = "";
            else
                root.closeRequested();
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

            Rectangle {
                id: toolbar
                width: Math.min(tools.implicitWidth + 12, parent.width - 24)
                height: tools.implicitHeight + 8
                x: Math.max(12, root.card.x + (root.card.width - width) / 2)
                y: (Math.max(8, root.card.y - height - 10) + height) * root.progress - height
                opacity: root.progress
                color: Theme.surface
                border.color: Theme.border
                radius: Theme.radius.xl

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
                        Layout.fillWidth: true
                        symbol: "check"
                        text: root.width > 520 ? Language.text("Готово") : ""
                        Accessible.name: Language.text("Готово")
                        filled: true
                        onClicked: root.closeRequested()
                    }
                }
            }

            Rectangle {
                id: catalog
                x: root.drawer.x; y: root.drawer.y
                width: root.drawer.width; height: root.drawer.height
                visible: width > 1
                opacity: root.drawerProgress
                color: Theme.surface
                border.color: Theme.border
                radius: Theme.radius.xl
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

                    ListView {
                        id: entries
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: 120
                        visible: !root.inspected
                        clip: true
                        spacing: 4
                        model: Widgets.Config.types.filter(id => root.label(id).toLowerCase().includes(search.text.trim().toLowerCase()))
                        ScrollBar.vertical: ScrollBar {}

                        delegate: Rectangle {
                            id: entry
                            required property string modelData
                            readonly property bool placed: !!Widgets.Config.get(modelData + "Enabled", root.monitor)
                            width: ListView.view?.width ?? 0
                            height: 42
                            radius: Theme.radius.md
                            color: root.selected === modelData ? Theme.accentContainer : Theme.surfaceVariant

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 2
                                spacing: 3

                                TonalButton {
                                    id: addButton
                                    Layout.fillWidth: true
                                    textAlignment: Text.AlignLeft
                                    quiet: true
                                    symbol: root.labels[entry.modelData]?.[1] ?? "overview"
                                    text: root.label(entry.modelData)
                                    onClicked: root.add(entry.modelData)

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
                                    text: entry.placed ? "−" : "+"
                                    quiet: true
                                    Accessible.name: Language.text(entry.placed ? "Убрать виджет" : "Добавить виджет")
                                    onClicked: {
                                        if (entry.placed)
                                            root.remove(entry.modelData);
                                        else
                                            root.add(entry.modelData);
                                    }
                                }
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
