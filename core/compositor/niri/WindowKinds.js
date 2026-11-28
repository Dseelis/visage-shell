.pragma library

function isPictureInPicture(window) {
    return /(?:firefox|zen|chrom(?:e|ium)|brave|vivaldi|edge|opera|helium)/i.test(window.app_id ?? "")
        && /^(?:picture[-‑ ]in[-‑ ]picture|картинка в картинке|картинка в картинці|зображення в зображенні|pip)$/i.test(window.title ?? "");
}

function alwaysFloating(window) {
    return isPictureInPicture(window)
        || /^(?:(?:org[.]kde[.])?dolphin|(?:io[.]github[.]lgse[.])?strata)$/i.test(window.app_id ?? "");
}
