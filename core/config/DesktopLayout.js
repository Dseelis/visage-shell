.pragma library

const kinds = [
    {id: "clock", title: "Часы на рабочем столе"},
    {id: "vitals", title: "Показатели на рабочем столе"}
];
function clamp(value) { return Math.max(0, Math.min(1, value)); }
function position(value, fallback, span) {
    const room = Math.max(0, span);
    return typeof value === "number" ? Math.round(clamp(value) * room) : Math.max(0, Math.min(room, fallback));
}
function normal(pixel, span, snap) {
    const placed = snap ? Math.round(pixel / 8) * 8 : pixel;
    return span > 0 ? clamp(placed / span) : 0;
}
