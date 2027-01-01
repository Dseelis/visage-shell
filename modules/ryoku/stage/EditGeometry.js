// Viewport and drawer geometry from Ryoku Stage Editor (GPL-3.0).

const MIN_SCALE = 0.2;
const MAX_SCALE = 0.86;

function usableArea(input) {
    const screenWidth = (input && input.screenWidth) || 0;
    const screenHeight = (input && input.screenHeight) || 0;
    const top = (input && input.insetTop) || 0;
    const bottom = (input && input.insetBottom) || 0;
    const left = (input && input.insetLeft) || 0;
    const right = (input && input.insetRight) || 0;
    return {
        x: left,
        y: top,
        width: Math.max(0, screenWidth - left - right),
        height: Math.max(0, screenHeight - top - bottom)
    };
}

function viewportGeometry(input) {
    const screenWidth = (input && input.screenWidth) || 0;
    const screenHeight = (input && input.screenHeight) || 0;
    const drawerWidth = (input && input.drawerWidth) || 0;
    const margin = (input && input.margin) || 0;
    const edgeMargin = (input && input.edgeMargin !== undefined)
        ? input.edgeMargin : margin;
    const chromeThickness = (input && input.chromeThickness) || 0;
    if (screenWidth <= 0 || screenHeight <= 0)
        return {
            scale: 1, x: 0, y: 0, width: screenWidth, height: screenHeight,
            area: { x: 0, y: 0, width: screenWidth, height: screenHeight }
        };

    const area = usableArea(input);
    const bandTop = chromeThickness > 0
        ? edgeMargin + chromeThickness + margin : margin;
    const bandBottom = margin + ((input && input.footerThickness) || 0);
    const roomX = area.width - drawerWidth - margin * 2
        - (drawerWidth > 0 ? edgeMargin : 0);
    const roomY = area.height - bandTop - bandBottom;
    const scale = Math.max(MIN_SCALE,
        Math.min(MAX_SCALE, roomX / screenWidth, roomY / screenHeight));
    const width = screenWidth * scale;
    const height = screenHeight * scale;

    return {
        scale: scale,

        x: area.x + (area.width - width) / 2,
        y: area.y + bandTop + (roomY - height) / 2,
        width: width,
        height: height,
        area: area,

        drawer: drawerWidth,
        margin: margin,
        edgeMargin: edgeMargin
    };
}

function drawerTravel(geometry) {
    if (!geometry || !(geometry.width > 0) || !geometry.area)
        return 0;
    const free = (geometry.area.width - geometry.width) / 2;
    const edge = geometry.edgeMargin !== undefined
        ? geometry.edgeMargin : (geometry.margin || 0);
    return Math.max(0,
        (geometry.drawer || 0) + (geometry.margin || 0) + edge - free);
}

function atProgress(geometry, progress, drawerShift) {
    const t = Math.max(0, Math.min(1, progress || 0));
    return {
        scale: 1 + (geometry.scale - 1) * t,
        x: (geometry.x - (drawerShift || 0)) * t,
        y: geometry.y * t
    };
}

function drawerRect(geometry, progress, drawerProgress, screenWidth, screenHeight) {
    const t = Math.max(0, Math.min(1, progress || 0));
    const p = Math.max(0, drawerProgress || 0) * t;
    const area = areaRect(geometry, progress, screenWidth, screenHeight);
    const card = cardRect(geometry, progress, screenWidth, screenHeight);
    const width = (geometry.drawer || 0) * p;
    const edge = geometry.edgeMargin !== undefined
        ? geometry.edgeMargin : (geometry.margin || 0);
    return {
        x: area.x + area.width - edge - width,
        y: card.y,
        width: width,
        height: card.height
    };
}

function areaRect(geometry, progress, screenWidth, screenHeight) {
    const t = Math.max(0, Math.min(1, progress || 0));
    const area = geometry.area || { x: 0, y: 0, width: screenWidth, height: screenHeight };
    return {
        x: area.x * t,
        y: area.y * t,
        width: screenWidth + (area.width - screenWidth) * t,
        height: screenHeight + (area.height - screenHeight) * t
    };
}

function cardRect(geometry, progress, screenWidth, screenHeight, drawerShift) {
    const applied = atProgress(geometry, progress, drawerShift);
    return {
        x: applied.x,
        y: applied.y,
        width: screenWidth * applied.scale,
        height: screenHeight * applied.scale
    };
}
