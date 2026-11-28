"""Read RyoStore registries and stage verified Fastfetch and qylock files."""

from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import shutil
import tempfile
import time
from urllib.parse import quote

ROOT = Path(__file__).resolve().parent.parent
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "visage-store/ryostore"
BASE = "https://raw.githubusercontent.com/Ryoku-dev/ryostore/main/"
SEED = ROOT / "assets/store/ryostore-index.json"
CATEGORIES = {"fastfetch": "fastfetch", "lockscreens": "sddm"}
MAX_REGISTRY = 512 * 1024
MAX_FILE = 256 * 1024 * 1024
MAX_TOTAL = 512 * 1024 * 1024
ID = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*")
HASH = re.compile(r"[a-f0-9]{64}")


def path_is_relative(path):
    return isinstance(path, str) and all(
        component not in ("", ".", "..") and not re.search(r"[\\\x00-\x1f\x7f]", component)
        for component in path.split("/")
    )


def file_url(path):
    return BASE + quote(path, safe="/")


def parse_registry(raw, category):
    document = json.loads(raw)
    if not isinstance(document, dict) or document.get("schema") != 1 or not isinstance(document.get(category), list):
        raise ValueError("Неподдерживаемый каталог RyoStore.")
    entries = {}
    for entry in document[category]:
        if not isinstance(entry, dict):
            continue
        slug = str(entry.get("id", ""))
        expected = f"{category}/{slug}"
        if not (ID.fullmatch(slug) and len(slug) <= 100 and entry.get("path") == expected
                and isinstance(entry.get("name"), str) and isinstance(entry.get("version"), str)
                and path_is_relative(entry.get("manifest")) and HASH.fullmatch(str(entry.get("manifestSha256", "")))):
            continue
        entries[f"ryo-{CATEGORIES[category]}-{slug}"] = {**entry, "registry": category}
    return entries


def registry(category, fetch, update, force):
    path = CACHE / (category + ".json")
    if update and (force or not path.exists() or time.time() - path.stat().st_mtime > 3600):
        try:
            raw = fetch(file_url(category + "/registry.json"), MAX_REGISTRY, timeout=4)
            entries = parse_registry(raw, category)
        except (OSError, ValueError, RuntimeError):
            offline = True
        else:
            CACHE.mkdir(parents=True, exist_ok=True)
            with tempfile.NamedTemporaryFile(dir=CACHE, delete=False) as staged:
                temporary = Path(staged.name)
                try:
                    staged.write(raw)
                    staged.close()
                    temporary.replace(path)
                finally:
                    temporary.unlink(missing_ok=True)
            return entries, False
    else:
        offline = False
    try:
        return parse_registry(path.read_bytes(), category), offline
    except (OSError, ValueError):
        bundled = json.loads(SEED.read_bytes())[category]
        return parse_registry(json.dumps(bundled), category), True


def catalogs(fetch, update=False, force=False):
    with ThreadPoolExecutor(max_workers=2) as pool:
        sources = tuple(pool.map(lambda category: registry(category, fetch, update, force), CATEGORIES))
    return {key: entry for entries, _ in sources for key, entry in entries.items()}, any(flag for _, flag in sources)


def manifest_files(entry, fetch):
    path = entry["path"] + "/" + entry["manifest"]
    raw = fetch(file_url(path), MAX_REGISTRY)
    if sha256(raw).hexdigest() != entry["manifestSha256"]:
        raise ValueError("Контрольная сумма манифеста RyoStore не совпала. Обновите каталог.")
    manifest = json.loads(raw)
    if (not isinstance(manifest, dict) or manifest.get("schema") != 1 or manifest.get("id") != entry["id"]
            or manifest.get("category") != entry["registry"] or manifest.get("version") != entry["version"]
            or not isinstance(manifest.get("files"), list) or len(manifest["files"]) > 2048):
        raise ValueError("Неподдерживаемый пакет RyoStore.")

    files = {}
    total = 0
    for file in manifest["files"]:
        if not isinstance(file, dict) or file.get("install") is not True:
            continue
        name = file.get("destination")
        size = file.get("size")
        if (not path_is_relative(name) or name in files or not path_is_relative(file.get("source"))
                or type(size) is not int or not 0 <= size <= MAX_FILE
                or not HASH.fullmatch(str(file.get("sha256", "")))):
            raise ValueError("Неподдерживаемый файл в пакете RyoStore.")
        total += size
        if total > MAX_TOTAL:
            raise ValueError("Слишком большой файл темы.")
        files[name] = file
    required = "Main.qml" if entry["registry"] == "lockscreens" else "config.jsonc"
    if required not in files:
        raise ValueError("В пакете RyoStore отсутствует основной файл темы.")
    return files


def stage(entry, target, fetch, parse_fastfetch):
    if entry.get("downloadPaused") is True:
        raise ValueError("Загрузки этой темы приостановлены в RyoStore.")
    files = manifest_files(entry, fetch)
    target.parent.mkdir(parents=True, exist_ok=True)
    greeter = entry["registry"] == "lockscreens"
    with tempfile.TemporaryDirectory(dir=target.parent) as directory:
        output = Path(directory) / "product"
        source = output / "theme" if greeter else output
        for name, file in files.items():
            data = fetch(file_url(entry["path"] + "/" + file["source"]), file["size"])
            if len(data) != file["size"] or sha256(data).hexdigest() != file["sha256"]:
                raise ValueError("Контрольная сумма файла RyoStore не совпала.")
            path = source / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        if greeter:
            host = ROOT / "assets/store/sddm-host"
            for name in ("Main.qml", "metadata.desktop"):
                shutil.copyfile(host / name, output / name)
            config = source / "theme.conf"
            if config.is_file():
                shutil.copyfile(config, output / "theme.conf")
            else:
                (output / "theme.conf").write_text("[General]\n")
            # Keep theme metadata and attribution in the original downloaded folder.
        else:
            parse_fastfetch((source / "config.jsonc").read_text())
        output.rename(target)
