.pragma library

const zones = ["left", "center", "right", "hidden"];
const widgets = [
    { id: "controls", title: "Быстрые настройки", icon: "settings" },
    { id: "launcher", title: "Приложения", icon: "applications" },
    { id: "workspaces", title: "Рабочие столы", icon: "overview" },
    { id: "windowTitle", title: "Заголовок окна", icon: "windows" },
    { id: "clock", title: "Часы и календарь", icon: "clock" },
    { id: "date", title: "Дата", icon: "clock" },
    { id: "media", title: "Медиаплеер", icon: "audio" },
    { id: "brightness", title: "Яркость", icon: "sun" },
    { id: "volume", title: "Громкость", icon: "audio" },
    { id: "battery", title: "Батарея", icon: "battery" },
    { id: "codex", title: "Codex", icon: "applications" },
    { id: "claude", title: "Claude", icon: "applications" },
    { id: "screenshot", title: "Снимок области экрана", icon: "screenshot" },
    { id: "wifi", title: "Wi-Fi", icon: "connectivity" },
    { id: "bluetooth", title: "Bluetooth", icon: "bluetooth" },
    { id: "tray", title: "Системный трей", icon: "applications" },
    { id: "systemMonitor", title: "Системный монитор", icon: "system" }
];

function describe(id) {
    return widgets.find(widget => widget.id === id) ?? { id: id, title: id, icon: "applications" };
}

function arrange(items, zoneFor) {
    const layout = {left: [], center: [], right: [], hidden: []};
    for (const id of items)
        (layout[zoneFor(id)] ?? layout.right).push(id);
    layout.hidden = widgets.map(widget => widget.id).filter(id => id !== "date" && !items.includes(id));
    return layout;
}

function move(layout, id, zone, before) {
    if (!zones.includes(zone) || (zone === "hidden" && id === "date") || id === before)
        return null;
    const next = {};
    for (const name of zones)
        next[name] = layout[name].filter(value => value !== id);
    let index = before ? next[zone].indexOf(before) : -1;
    if (index < 0)
        index = next[zone].length;
    next[zone].splice(index, 0, id);
    return next;
}
