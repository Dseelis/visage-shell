.pragma library

const defaultSettings = {
    shape: "islands", itemStyle: "pills", edgeFlow: false, margin: 6,
    width: 98, height: 42, radius: 21, opacity: 95
};

const presets = [
    { title: "Парящая", settings: { shape: "float", itemStyle: "pills", edgeFlow: false, margin: 8, width: 92, height: 44, radius: 22, opacity: 95 } },
    { title: "Островки", settings: defaultSettings },
    { title: "У края", settings: { shape: "rounded", itemStyle: "pills", edgeFlow: true, margin: 0, width: 100, height: 42, radius: 18, opacity: 95 } },
    { title: "Сплошная", settings: { shape: "flat", itemStyle: "solid", edgeFlow: false, margin: 0, width: 100, height: 36, radius: 0, opacity: 97 } }
];

function shape(settings) {
    const configured = settings.shape ?? "islands";
    return settings.itemStyle === "solid" && configured === "islands" ? "flat" : configured;
}

function color(base, opacity) {
    const alpha = Math.max(0, Math.min(100, opacity)) / 100;
    return Qt.rgba(base.r, base.g, base.b, alpha);
}

function dockInset(settings) {
    const sharedEdge = (settings.side ?? "top") === (settings.dockSide ?? "bottom");
    return 6 + (sharedEdge && !settings.autoHide ? (settings.height ?? 40) + (settings.margin ?? 0) : 0);
}
