"""Session settings and startup help shared by First Setup and Visage Core."""
import os
from pathlib import Path
import re
import runpy
import shutil

HERE = Path(__file__).resolve().parent
DESKTOP = runpy.run_path(str(HERE / "desktop-settings.py"))
RUN = DESKTOP["run"]
XDG_CONFIG = DESKTOP["CONFIG"]


def region(selection=None):
    locales = sorted(item for item in RUN("locale", "-a").splitlines()
                     if re.fullmatch(r"[A-Za-z0-9_.@-]+", item))
    path = XDG_CONFIG / "environment.d/80-visage-region.conf"
    current = os.environ.get("LANG", "C.UTF-8")
    if path.is_file():
        stored = path.read_text().removeprefix("LANG=").strip()
        if stored in locales:
            current = stored
    if selection is not None:
        if selection not in locales:
            raise ValueError("Locale is not installed")
        path.parent.mkdir(parents=True, exist_ok=True)
        DESKTOP["atomic_write"](path, "LANG=" + selection + "\n")
        current = selection
    match = next((locale for locale in locales
                  if locale.lower().replace("-", "") == current.lower().replace("-", "")), current)
    return {"locales": locales, "current": match}


def icons(selection=None):
    if not shutil.which("gsettings"):
        raise RuntimeError("GSettings is unavailable")
    data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    roots = [Path.home() / ".icons", data / "icons"]
    roots.extend(Path(directory) / "icons"
                 for directory in os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":"))
    themes = sorted({file.parent.name for root in roots for file in root.glob("*/index.theme")
                     if re.fullmatch(r"[A-Za-z0-9_.-]+", file.parent.name)}, key=str.casefold)
    schema, key = "org.gnome.desktop.interface", "icon-theme"
    current = RUN("gsettings", "get", schema, key).strip("'")
    if selection is not None:
        if selection not in themes:
            raise ValueError("Icon theme is not installed")
        RUN("gsettings", "set", schema, key, selection)
        current = RUN("gsettings", "get", schema, key).strip("'")
        if selection != current:
            raise RuntimeError("Could not apply the icon theme")
    return {"themes": themes, "current": current}


def setup_bindings():
    path = DESKTOP["NIRI"]
    parser = runpy.run_path(str(HERE / "niri-shortcuts.py"))
    actions = {
        "toggle-overview": "Обзор",
        "focus-column-left": "Предыдущая колонка",
        "focus-column-right": "Следующая колонка",
        "close-window": "Закрыть окно",
        "focus-workspace-up": "Предыдущее рабочее пространство",
        "focus-workspace-down": "Следующее рабочее пространство",
        "spawn qs ipc call shell toggleLauncher": "Меню приложений",
        "spawn qs ipc call shell toggleSettings": "Настройки",
    }
    found = {}
    for bind in parser["bindings"](path, set()):
        for action, title in actions.items():
            if bind["action"] == action:
                found.setdefault(title, {"key": bind["key"], "title": title})
    return list(found.values())
