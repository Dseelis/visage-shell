pragma ComponentBehavior: Bound
import QtQuick
import "Singletons"
import "clock"
import "calendar"
import "stats"
import "notes"
import "dayprogress"
import "shape"
import "ailimits"
import "../stage" as Stage

Item {
    id: root

    required property string monitor
    property var editor: null
    property Item wallpaperSource: null
    property bool editing: false
    signal widgetMenuRequested(real x, real y)

    function updateEditing() {
        for (let i = 0; i < slots.count; ++i) {
            if (slots.itemAt(i)?.widgetSlot.editing) {
                editing = true;
                return;
            }
        }
        editing = false;
    }

    // The Stage Editor's guides share the slots' 32-pixel snapping grid.
    Loader {
        anchors.fill: parent
        active: !!root.editor?.open && root.editor.snap && (!!root.editor.moving || !!root.editor.dragged)
        sourceComponent: Item {
            Repeater {
                model: Math.ceil(root.width / 32) - 1
                Rectangle {
                    required property int index
                    x: (index + 1) * 32
                    width: 1
                    height: root.height
                    color: Qt.alpha(Theme.ink, 0.17)
                }
            }
            Repeater {
                model: Math.ceil(root.height / 32) - 1
                Rectangle {
                    required property int index
                    y: (index + 1) * 32
                    width: root.width
                    height: 1
                    color: Qt.alpha(Theme.ink, 0.17)
                }
            }
        }
    }

    function slotFor(widget) {
        const index = Config.types.indexOf(widget);
        return index >= 0 ? slots.itemAt(index)?.widgetSlot : null;
    }

    Repeater {
        id: slots
        model: Config.types
        Item {
            id: entry
            required property string modelData
            property alias widgetSlot: slot
            anchors.fill: parent
            z: root.editor?.open && root.editor.selected === modelData ? 1 : 0
            WidgetSlot {
                id: slot
                visible: !!Config.get(widget + "Enabled", root.monitor)
                widget: entry.modelData
                monitor: root.monitor
                anchor: Config.get(widget + "Anchor", monitor)
                freeX: Config.get(widget + "X", monitor)
                freeY: Config.get(widget + "Y", monitor)
                locked: Config.get(widget + "Locked", monitor)
                scaleCfg: Config.get(widget + "Scale", monitor)
                bg: Config.get(widget + "Bg", monitor)
                composing: root.editor?.open ?? false
                snapEnabled: !composing || root.editor.snap
                onEditingChanged: root.updateEditing()
                onMenuRequested: (x, y, widget) => root.widgetMenuRequested(x, y)
                onDropped: commitGesture()
                onResized: commitGesture()
                onDraggingChanged: {
                    if (composing && dragging)
                        root.editor.moving = slot;
                    else if (root.editor?.moving === slot)
                        root.editor.moving = null;
                }

                function commitGesture() {
                    if (composing && gestureBefore)
                        root.editor.remember(widget, gestureBefore.placement);
                    gestureBefore = null;
                }
                Loader {
                    property real underL: Scheme.wallLstar
                    property string inkColorA: ""
                    property real s: slot.scaleCfg
                    active: slot.visible
                    sourceComponent: {
                        switch (slot.widget) {
                        case "clock": return clockFace;
                        case "calendar": return calendarFace;
                        case "stats": return statsFace;
                        case "notes": return notesFace;
                        case "dayprogress": return progressFace;
                        case "shape": return shapeFace;
                        case "ailimits": return ailimitsFace;
                        }
                        return null;
                    }
                    id: widgetFace
                    property bool editing: item?.editing ?? false
                    property bool managesOwnEffects: item?.managesOwnEffects ?? false

                    Component { id: clockFace; Clock { s: widgetFace.s; underL: widgetFace.underL; inkColorA: widgetFace.inkColorA } }
                    Component {
                        id: calendarFace
                        CalendarWidget {
                            s: widgetFace.s
                            underL: widgetFace.underL
                            inkColorA: widgetFace.inkColorA
                            style: Config.get("calendarStyle", root.monitor)
                            wallpaperSource: root.wallpaperSource
                            wallpaperRect: Qt.rect(slot.x, slot.y, slot.width, slot.height)
                            weeks: Config.get("calendarWeeks")
                            showWeekNumbers: Config.get("calendarWeekNumbers")
                            holidayRegion: Config.get("calendarHolidayRegion")
                        }
                    }
                    Component { id: statsFace; StatsWidget { s: widgetFace.s; underL: widgetFace.underL; inkColorA: widgetFace.inkColorA } }
                    Component {
                        id: notesFace
                        NotesWidget {
                            s: widgetFace.s
                            underL: widgetFace.underL
                            inkColorA: widgetFace.inkColorA
                            wLogical: Config.get("notesWidth")
                            hLogical: Config.get("notesHeight")
                        }
                    }
                    Component { id: progressFace; DayProgressWidget { s: widgetFace.s; underL: widgetFace.underL; inkColorA: widgetFace.inkColorA } }
                    Component { id: shapeFace; ShapeWidget { s: widgetFace.s; underL: widgetFace.underL; inkColorA: widgetFace.inkColorA } }
                    Component { id: ailimitsFace; AiLimitsWidget { s: widgetFace.s; underL: widgetFace.underL; inkColorA: widgetFace.inkColorA } }
                }
            }

            Loader {
                anchors.fill: parent
                active: !!root.editor?.open && slot.visible
                sourceComponent: Item {
                    Stage.WidgetOutline {
                        slot: entry.widgetSlot
                        title: root.editor.label(entry.modelData)
                        selected: root.editor.selected === entry.modelData
                        counterScale: 1 / root.editor.transformValues.scale
                        onPicked: root.editor.select(entry.modelData)
                        onInspect: root.editor.inspect(entry.modelData)
                        onRemove: root.editor.remove(entry.modelData)
                    }
                }
            }
        }
    }
}
