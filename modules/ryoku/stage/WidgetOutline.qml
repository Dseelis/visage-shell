// Adapted from Ryoku's StageOutline for the shared WidgetSlot gestures.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core.config
import qs.core.theme

Item {
    id: root

    required property Item slot
    required property string title
    required property bool selected
    required property real counterScale
    signal picked()
    signal inspect()
    signal remove()

    x: slot.x
    y: slot.y
    width: slot.width
    height: slot.height
    visible: slot.visible && width > 1 && height > 1

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.width: Math.ceil(root.counterScale)
        border.color: root.selected ? Theme.primary : Qt.alpha(Theme.textPrimary, hover.hovered ? 0.8 : 0.36)
        radius: Theme.radius.sm * root.counterScale
    }

    HoverHandler { id: hover }

    MouseArea {
        id: movement
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.slot.locked ? Qt.ArrowCursor : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        preventStealing: true
        onPressed: mouse => {
            root.picked();
            if (mouse.button === Qt.RightButton)
                root.inspect();
            else
                root.slot.stageBeginMove(mapToItem(root.slot.parent, mouse.x, mouse.y), mouse.modifiers);
        }
        onPositionChanged: mouse => root.slot.stageUpdateMove(mapToItem(root.slot.parent, mouse.x, mouse.y), mouse.modifiers)
        onReleased: mouse => root.slot.stageEndMove(mouse.modifiers)
        onCanceled: root.slot.stageCancelMove()
        onDoubleClicked: mouse => { if (mouse.button === Qt.LeftButton) root.inspect(); }
    }

    Repeater {
        model: root.selected && !root.slot.locked ? ["tl", "tr", "bl", "br"] : []
        Rectangle {
            id: corner
            required property string modelData
            readonly property bool leftSide: modelData.includes("l")
            readonly property bool topSide: modelData.includes("t")
            x: (leftSide ? 0 : root.width) - width / 2
            y: (topSide ? 0 : root.height) - height / 2
            width: 9 * root.counterScale
            height: width
            radius: width / 2
            color: Theme.primary
            border.color: Theme.onPrimary
            border.width: 1

            MouseArea {
                anchors.fill: parent
                anchors.margins: -3 * root.counterScale
                preventStealing: true
                cursorShape: corner.leftSide === corner.topSide ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                onPressed: mouse => root.slot.stageBeginResize(corner.modelData,
                    mapToItem(root.slot.parent, mouse.x, mouse.y), mouse.modifiers)
                onPositionChanged: mouse => root.slot.stageUpdateResize(
                    mapToItem(root.slot.parent, mouse.x, mouse.y), mouse.modifiers)
                onReleased: root.slot.stageEndResize()
                onCanceled: root.slot.stageCancelResize()
                onDoubleClicked: root.slot.stageResetScale()
            }
        }
    }

    Rectangle {
        id: actions
        visible: root.selected && !root.slot.dragging && !root.slot.resizing
        x: Math.max(-root.x, Math.min(0, root.slot.parent.width - root.x - width * scale))
        y: root.y >= (height + 5) * scale ? -(height + 5) * scale : root.height + 5 * scale
        scale: root.counterScale
        transformOrigin: Item.TopLeft
        width: controls.implicitWidth + 8
        height: controls.implicitHeight + 4
        radius: Theme.radius.md
        color: Theme.surface
        border.color: Theme.border

        RowLayout {
            id: controls
            anchors.centerIn: parent
            spacing: 2

            Text {
                Layout.leftMargin: 6
                text: root.title
                font.pixelSize: Theme.fontSize.sm
                color: Theme.textPrimary
            }
            TonalButton {
                symbol: "settings"; quiet: true; implicitHeight: 28
                Accessible.name: Language.text("Настройки виджета")
                onClicked: root.inspect()
            }
            TonalButton {
                symbol: "close"; quiet: true; implicitHeight: 28
                Accessible.name: Language.text("Убрать виджет")
                onClicked: root.remove()
            }
        }
    }
}
