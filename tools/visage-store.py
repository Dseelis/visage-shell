"""Curated Fastfetch presets and SDDM themes for Visage Store."""

from io import BytesIO
import json
import os
import re
from pathlib import Path, PurePosixPath
import runpy
import shutil
import sys
import tarfile
import tempfile
from urllib.error import URLError
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parent.parent
FASTFETCH = runpy.run_path(str(ROOT / "tools/fastfetch-settings.py"))
RYO = runpy.run_path(str(ROOT / "tools/ryostore-source.py"))
SDDM = runpy.run_path(str(ROOT / "tools/sddm-theme.py"))
DATA = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
SYSTEM_PRESETS = Path("/usr/share/fastfetch/presets")
SYSTEM_THEMES = Path("/usr/share/sddm/themes")
FASTFETCH_URL = "https://raw.githubusercontent.com/fastfetch-cli/fastfetch/2.71.0/presets/"
SDDM_URL = "https://codeload.github.com/sddm/sddm/tar.gz/refs/tags/v0.21.0"
MAX_ARCHIVE = 16 * 1024 * 1024

CATALOG = {
    "amaterasu": ("fastfetch", "Amaterasu 天照", "Киноварный акцент и японский знак вместо логотипа дистрибутива.", "#e49a82", ""),
    "neofetch": ("fastfetch", "Neofetch", "Классическая раскладка Neofetch.", "#8ab4f8", ""),
    "paleofetch": ("fastfetch", "Paleofetch", "Компактные блоки с данными о системе, батарее и железе.", "#a4c984", ""),
    "screenfetch": ("fastfetch", "Screenfetch", "Терминальный профиль с данными об окружении и диске.", "#a697ed", ""),
    "elarun": ("sddm", "Elarun", "Графитовый экран входа с холодным синим фоном.", "#7596c5", "elarun.jpg"),
    "maldives": ("sddm", "Maldives", "Фотография побережья и лаконичная форма входа.", "#73c6c5", "maldives.jpg"),
    "maya": ("sddm", "Maya", "Экран входа в стиле Material с ярким акцентом.", "#df83aa", "screenshots/hi_IN.png"),
}


def destination(key):
    if CATALOG[key][0] == "fastfetch":
        return DATA / "fastfetch/presets" / f"visage-{key}.jsonc"
    return DATA / "visage-store/sddm" / key


def downloaded(key):
    target = destination(key)
    return target.is_file() if CATALOG[key][0] == "fastfetch" else (target / "metadata.desktop").is_file()


def item(key):
    category, name, description, accent, artwork = CATALOG[key]
    target = destination(key)
    image = next((base / artwork for base in (target, SYSTEM_THEMES / key) if artwork and (base / artwork).is_file()), None)
    return {"id": key, "category": category, "name": name, "description": description,
            "accent": accent, "image": image.as_uri() if image else "",
            "downloaded": downloaded(key), "path": str(target)}


def ryo_destination(key, entry):
    if entry["registry"] == "fastfetch":
        return DATA / "visage-store/fastfetch" / key.removeprefix("ryo-fastfetch-")
    return DATA / "visage-store/sddm" / key


def ryo_item(key, entry):
    target = ryo_destination(key, entry)
    category = RYO["CATEGORIES"][entry["registry"]]
    required = "config.jsonc" if category == "fastfetch" else "metadata.desktop"
    preview = entry.get("preview")
    accent = str(entry.get("accent", ""))
    return {"id": key, "category": category, "name": entry["name"],
            "description": entry.get("summary") or entry.get("author", ""),
            "author": entry.get("author", ""), "source": "RyoStore",
            "accent": accent if re.fullmatch(r"#[0-9a-fA-F]{6}", accent) else "#7596c5",
            "image": RYO["file_url"](entry["path"] + "/" + preview) if RYO["path_is_relative"](preview) else "",
            "paused": entry.get("downloadPaused") is True,
            "downloaded": (target / required).is_file(), "path": str(target)}


def fetch(url, limit, timeout=10):
    try:
        with urlopen(url, timeout=timeout) as response:
            content = response.read(limit + 1)
    except (OSError, URLError) as error:
        raise RuntimeError("Не удалось скачать тему.") from error
    if len(content) > limit:
        raise ValueError("Слишком большой файл темы.")
    return content


def extract_theme(archive, key, output):
    prefix = ("sddm-0.21.0", "data", "themes", key)
    total = 0
    with tarfile.open(fileobj=BytesIO(archive), mode="r:gz") as source:
        for member in source:
            parts = PurePosixPath(member.name).parts
            if parts[:4] != prefix or len(parts) == 4:
                continue
            if ".." in parts or not (member.isdir() or member.isfile()):
                raise ValueError("В архиве темы есть неподдерживаемый файл.")
            path = output.joinpath(*parts[4:])
            if member.isdir():
                path.mkdir(parents=True, exist_ok=True)
                continue
            total += member.size
            if total > MAX_ARCHIVE:
                raise ValueError("Слишком большой файл темы.")
            path.parent.mkdir(parents=True, exist_ok=True)
            with source.extractfile(member) as data, path.open("xb") as copy:
                shutil.copyfileobj(data, copy)


def download(key):
    target = destination(key)
    if downloaded(key):
        return
    target.parent.mkdir(parents=True, exist_ok=True)
    if CATALOG[key][0] == "fastfetch":
        local = ROOT / "assets/store/amaterasu.jsonc" if key == "amaterasu" else SYSTEM_PRESETS / (key + ".jsonc")
        source = local.read_text() if local.is_file() else fetch(FASTFETCH_URL + key + ".jsonc", 128 * 1024).decode()
        FASTFETCH["parse_jsonc"](source)
        FASTFETCH["DESKTOP"]["atomic_write"](target, source)
        return

    local = SYSTEM_THEMES / key
    with tempfile.TemporaryDirectory(dir=target.parent) as stage:
        output = Path(stage) / key
        if (local / "metadata.desktop").is_file():
            shutil.copytree(local, output)
        else:
            extract_theme(fetch(SDDM_URL, MAX_ARCHIVE), key, output)
        if not (output / "metadata.desktop").is_file() or not (output / "Main.qml").is_file():
            raise ValueError("В архиве отсутствует тема SDDM.")
        output.rename(target)


def remote_fastfetch(target, entry):
    document = FASTFETCH["parse_jsonc"]((target / "config.jsonc").read_text())
    if isinstance(document.get("modules"), list):
        document["modules"] = [module for module in document["modules"]
                               if str(FASTFETCH["module_type"](module)).casefold() != "command"]
    if isinstance(logo := document.get("logo"), dict):
        if str(logo.get("type", "")).casefold() == "command-raw":
            document["logo"] = {"type": "none"}
        elif isinstance(source := logo.get("source"), str):
            old_path = "ryoku/fastfetch/" + entry["id"] + "/"
            relative = source.split(old_path, 1)[-1]
            if RYO["path_is_relative"](relative) and (target / relative).is_file():
                logo["source"] = str(target / relative)
    return json.dumps(document, ensure_ascii=False)


def sddm_action(action, key, target):
    if action == "preview":
        return SDDM["preview"](target)
    if action == "open-apply-terminal":
        return {"command": SDDM["terminal_command"](key)}
    return SDDM["apply"](key, target, terminal=action == "apply-terminal")


def fastfetch_action(action, source):
    settings = FASTFETCH["settings"]
    if action == "preview":
        return settings("preview", source)
    return settings("save", source, settings()["version"])


def remote_action(action, key):
    entries, _ = RYO["catalogs"](fetch)
    if key not in entries:
        raise ValueError("Тема отсутствует в каталоге.")
    entry = entries[key]
    target = ryo_destination(key, entry)
    card = ryo_item(key, entry)
    if action == "download":
        if not card["downloaded"]:
            RYO["stage"](entry, target, fetch, FASTFETCH["parse_jsonc"])
        return {"item": ryo_item(key, entry)}
    if not card["downloaded"]:
        raise ValueError("Сначала скачайте тему.")
    if card["category"] == "fastfetch" and action in ("preview", "apply"):
        return fastfetch_action(action, remote_fastfetch(target, entry))
    if card["category"] == "sddm" and action in ("preview", "apply", "open-apply-terminal", "apply-terminal"):
        return sddm_action(action, key, target)
    raise ValueError("Unknown store action")


def store(action="list", key=""):
    if action == "sddm-status":
        return {"activeSddm": SDDM["active_key"]()}
    if action in ("list", "refresh"):
        entries, cached = RYO["catalogs"](fetch, update=True, force=action == "refresh")
        return {"items": [item(key) for key in CATALOG] + [ryo_item(key, entry) for key, entry in entries.items()],
                "cached": cached, "activeSddm": SDDM["active_key"]()}
    if key.startswith(("ryo-fastfetch-", "ryo-sddm-")):
        return remote_action(action, key)
    if key not in CATALOG:
        raise ValueError("Тема отсутствует в каталоге.")
    if action == "download":
        download(key)
        return {"item": item(key)}
    if not downloaded(key):
        raise ValueError("Сначала скачайте тему.")
    if CATALOG[key][0] == "fastfetch" and action in ("preview", "apply"):
        return fastfetch_action(action, destination(key).read_text())
    if CATALOG[key][0] == "sddm" and action in ("preview", "apply", "open-apply-terminal", "apply-terminal"):
        return sddm_action(action, key, destination(key))
    raise ValueError("Unknown store action")


if __name__ == "__main__":
    try:
        _, operation, *args = sys.argv
        if operation != "visage-store":
            raise ValueError("Unknown settings operation")
        result = store(*args)
        if args[:1] == ["apply-terminal"]:
            print("Тема сохранена. SDDM покажет её при следующем входе.")
        else:
            print(json.dumps(result, ensure_ascii=False))
    except Exception as error:
        print(error, file=sys.stderr)
        sys.exit(1)
