import QtQuick
import Quickshell
import qs.core.utils
import qs.core.theme

PopupWindow {
    id: root

    property bool exclusive: true
    property Item animatedContent
    signal opening()
    signal closing()

    visible: false
    grabFocus: true

    RevealMotion { id: entry; active: root.visible; duration: Theme.duration.fast }

    Binding {
        target: root.animatedContent
        property: "opacity"
        value: entry.progress
        when: !!root.animatedContent
    }
    Binding {
        target: root.animatedContent
        property: "scale"
        value: Theme.fullMotion ? 0.97 + 0.03 * entry.progress : 1
        when: !!root.animatedContent
    }

    function show() {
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
    }
    Component.onDestruction: PopupCoordinator.release(root)
}
