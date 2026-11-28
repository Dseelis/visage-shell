pragma Singleton
import QtQuick
import Quickshell
import qs.core.utils

// Event Bus. Формат имён: domain.eventName (theme.updated, compositor.statusChanged)
Singleton {
    id: root

    property var _handlers: ({})
    property int _seq: 0

    // Возвращает id подписки для Events.off()
    function on(eventName, callback) {
        return _add(eventName, callback, false);
    }

    function once(eventName, callback) {
        return _add(eventName, callback, true);
    }

    function off(eventName, subscriptionId) {
        const list = _handlers[eventName];
        if (!list)
            return;
        _handlers[eventName] = list.filter(h => h.id !== subscriptionId);
    }

    function emit(eventName, payload) {
        const list = _handlers[eventName];
        if (!list)
            return;

        // копия: подписчик может отписаться во время emit
        for (const h of list.slice()) {
            if (h.once)
                off(eventName, h.id);
            try {
                h.cb(payload);
            } catch (e) {
                // ошибка одного подписчика не должна ломать остальных
                Logger.error("Events", "handler failed for '" + eventName + "': " + e);
            }
        }
    }

    function _add(eventName, callback, once) {
        const id = ++_seq;
        if (!_handlers[eventName])
            _handlers[eventName] = [];
        _handlers[eventName].push({ id: id, cb: callback, once: once });
        return id;
    }
}
