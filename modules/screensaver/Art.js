.pragma library

const effects = ["decrypt", "rain", "beams", "wave", "typewriter", "hearts", "glitch"];
const limit = 8192;
const defaultArt = [
    "██   ██ ██ ██████  █████   ██████ ███████",
    "██   ██ ██ ██     ██   ██ ██      ██     ",
    "██   ██ ██ ██████ ███████ ██  ███ █████  ",
    " ██ ██  ██     ██ ██   ██ ██   ██ ██     ",
    "  ███   ██ ██████ ██   ██  ██████ ███████"
].join("\n");

// Нормализует пользовательский арт перед сохранением: переводы строк, табы, лимит длины.
function sanitize(value) {
    return String(value === undefined || value === null ? "" : value)
        .replace(/\r\n?/g, "\n")
        .replace(/\t/g, "    ")
        .slice(0, limit);
}

function displayText(value) {
    const source = typeof value === "string" && value.trim() ? value : defaultArt;
    return source.replace(/\r\n?/g, "\n").replace(/\t/g, "    ");
}
