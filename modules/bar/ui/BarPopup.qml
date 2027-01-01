import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core.theme
import qs.core.utils

PanelWindow {
    id: root

    required property Item target
    required property bool atBottom
    required property int popupWidth
    required property int popupHeight
    property bool alignLeft: false
    property bool sideways: false
    property int gap: 3
    property bool exclusive: true
    property Item animatedContent
    default property alias popupContent: card.data

    signal opening()
    signal closing()

    readonly property var triggerWindow: target?.QsWindow.window ?? null
    readonly property var parentMenu: triggerWindow?.isBarPopup ? triggerWindow : null
    readonly property bool isBarPopup: true
    readonly property var barWindow: parentMenu?.barWindow ?? triggerWindow
    readonly property int barInset: atBottom ? (barWindow?.margins.bottom ?? 0) : (barWindow?.margins.top ?? 0)
    readonly property int barHeight: barWindow?.barHeight ?? barWindow?.height ?? 0
    readonly property int barY: atBottom ? height - barHeight - barInset : barInset
    readonly property rect popupRect: Qt.rect(card.x, card.y, card.width, card.height)
    readonly property point targetOrigin: {
        if (!target || !triggerWindow)
            return Qt.point(0, 0);
        // Re-evaluate the mapping when the bar changes geometry or the menu opens.
        const parentWidth = triggerWindow.width;
        const buttonX = target.x;
        const open = visible;
        const layout = triggerWindow.windowTransform;
        return target.mapToItem(triggerWindow.contentItem, 0, 0);
    }

    visible: false
    screen: barWindow?.screen ?? null
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "visage-bar-popup"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    // A layer-shell surface keeps the panel clickable while the menu is open.
    // The outer area dismisses the menu, and a nested tray menu leaves its parent usable.
    mask: Region {
        width: root.width
        height: root.height
        Region {
            y: root.barY
            width: root.width
            height: root.barHeight
            intersection: Intersection.Subtract
        }
        Region {
            x: root.parentMenu?.popupRect.x ?? 0
            y: root.parentMenu?.popupRect.y ?? 0
            width: root.parentMenu?.popupRect.width ?? 0
            height: root.parentMenu?.popupRect.height ?? 0
            intersection: Intersection.Subtract
        }
        Region { item: card; intersection: Intersection.Combine }
    }

    function show() {
        if (visible)
            return;
        if (exclusive)
            PopupCoordinator.claim(root);
        opening();
        visible = true;
    }

    function hidePopup() {
        if (visible) {
            closing();
            visible = false;
        }
    }

    function toggle() {
        if (visible)
            hidePopup();
        else
            show();
    }

    onVisibleChanged: {
        if (!visible)
            PopupCoordinator.release(root);
        else
            Qt.callLater(() => { if (root.visible) card.forceActiveFocus(); });
    }
    Component.onDestruction: PopupCoordinator.release(root)

    Shortcut {
        sequence: "Escape"
        enabled: root.visible && !root.parentMenu
        onActivated: root.hidePopup()
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: root.hidePopup()
    }

    RevealMotion { id: entry; active: root.visible; duration: Theme.duration.normal }

    Binding {
        target: root.animatedContent
        property: "opacity"
        value: entry.progress
        when: !!root.animatedContent
    }

    FocusScope {
        id: card

        readonly property real anchorX: root.targetOrigin.x + (root.parentMenu ? 0 : (root.barWindow?.margins.left ?? 0))
        readonly property real leftOfTarget: anchorX - width - root.gap
        readonly property real wantedX: root.sideways
            ? (leftOfTarget >= 4 ? leftOfTarget : anchorX + (root.target?.width ?? 0) + root.gap)
            : root.alignLeft ? anchorX : anchorX + (root.target?.width ?? 0) - width
        width: Math.min(root.popupWidth, Math.max(1, root.width - 8))
        height: Math.min(root.popupHeight, Math.max(1, root.height - root.barHeight - root.barInset - root.gap - 4))
        x: Math.max(4, Math.min(root.width - width - 4, wantedX))
        y: root.sideways
            ? Math.max(4, Math.min(root.height - height - 4, root.targetOrigin.y - (height - (root.target?.height ?? 0)) / 2))
            : root.atBottom ? root.barY - root.gap - height : root.barY + root.barHeight + root.gap

        transform: [
            Scale {
                origin.x: root.sideways ? (card.leftOfTarget >= 4 ? card.width : 0)
                    : Math.max(0, Math.min(card.width, card.anchorX + (root.target?.width ?? 0) / 2 - card.x))
                origin.y: root.sideways ? card.height / 2 : root.atBottom ? card.height : 0
                xScale: 0.98 + 0.02 * entry.progress
                yScale: 0.98 + 0.02 * entry.progress
            },
            Translate {
                x: root.sideways ? (1 - entry.progress) * (card.leftOfTarget >= 4 ? 6 : -6) : 0
                y: root.sideways ? 0 : (1 - entry.progress) * (root.atBottom ? 6 : -6)
            }
        ]

        Keys.onEscapePressed: root.hidePopup()
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            z: -1
        }
    }
}
