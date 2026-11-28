pragma Singleton

import Quickshell

Singleton {
    property var current: null

    function close() {
        if (current)
            current.hidePopup();
    }

    function claim(popup) {
        if (current === popup)
            return;
        close();
        current = popup;
    }

    function release(popup) {
        if (current === popup)
            current = null;
    }
}
