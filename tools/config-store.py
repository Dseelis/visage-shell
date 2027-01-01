"""Component settings, with a read-only compatibility layer for appearance.json."""
import json
import os
from pathlib import Path
import tempfile

BASE = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "my-de"
LEGACY = BASE / "appearance.json"
MODULES = BASE / "settings.d"
SECTIONS = {"theme", "interface", "typography", "motion", "display", "power", "wallpaper",
            "bar", "defaults", "windows", "updates", "notifications", "clipboard",
            "launcher", "monitors", "widgets", "idle", "visual", "audio"}


def read(path):
    try:
        value = json.loads(path.read_text())
    except FileNotFoundError:
        return {}
    if not isinstance(value, dict):
        raise ValueError(f"{path.name}: expected an object")
    return value


def normalize_theme(settings):
    theme = settings.get("theme")
    if not isinstance(theme, dict):
        return settings
    legacy = theme.pop("amaterasu", None)
    profile = theme.get("visage")
    if isinstance(legacy, dict):
        theme["visage"] = {**legacy, **(profile if isinstance(profile, dict) else {})}
    if theme.get("style") == "amaterasu":
        theme["style"] = "visage"
    return settings


def snapshot():
    result = read(LEGACY)
    for path in sorted(MODULES.glob("*.json")):
        if path.stem in SECTIONS:
            result[path.stem] = read(path)
    return normalize_theme(result)


def write(path, values):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as stream:
        temporary = Path(stream.name)
        try:
            json.dump(values, stream, ensure_ascii=False, indent=2)
            stream.write("\n")
            stream.flush()
            temporary.replace(path)
        finally:
            temporary.unlink(missing_ok=True)


def save(values, sections):
    normalize_theme(values)
    before = {}
    try:
        for section in sorted(sections):
            if section not in SECTIONS:
                continue
            path = MODULES / (section + ".json")
            before[path] = read(path) if path.exists() else None
            if section in values:
                write(path, values[section])
            else:
                path.unlink(missing_ok=True)
    except (OSError, ValueError):
        for path, value in before.items():
            if value is None:
                path.unlink(missing_ok=True)
            else:
                write(path, value)
        raise
