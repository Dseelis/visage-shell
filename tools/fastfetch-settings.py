"""Read, preview and save the user's Fastfetch configuration."""

import hashlib
import json
from pathlib import Path
import fcntl
import io
import os
import re
import runpy
import shutil
import sys
import tempfile

DESKTOP = runpy.run_path(str(Path(__file__).with_name("desktop-settings.py")))
CONFIG = DESKTOP["CONFIG"] / "fastfetch/config.jsonc"
DEFAULT = {
    "modules": ["title", "separator", "os", "host", "kernel", "uptime", "wm",
                "terminal", "cpu", "gpu", "memory", "battery", "break", "colors"],
}
STRING = r'"(?:\\.|[^"\\])*"'


def parse_jsonc(source):
    clean = re.sub(fr'{STRING}|//[^\r\n]*|/\*.*?\*/',
                   lambda match: match[0] if match[0].startswith('"') else " " + "\n" * match[0].count("\n"),
                   source, flags=re.DOTALL)
    clean = re.sub(fr'{STRING}|,(?=\s*[}}\]])',
                   lambda match: "" if match[0] == "," else match[0], clean)
    document = json.loads(clean)
    if not isinstance(document, dict):
        raise ValueError("Fastfetch configuration must contain a JSON object")
    return document


def version(source):
    return hashlib.sha256(source.encode()).hexdigest() if source is not None else ""


def module_type(module):
    return module.get("type", "") if isinstance(module, dict) else module


def preview(binary, document):
    # Preserve custom extensions in the saved file while keeping the preview text-only.
    sample = document.copy()
    if isinstance(logo := sample.get("logo"), dict) and str(logo.get("type", "")).lower() not in (
        "", "auto", "builtin", "small", "none", "data", "data-raw", "file", "file-raw",
    ):
        sample["logo"] = {"type": "auto"}
    if isinstance(sample.get("modules"), list):
        sample["modules"] = [module for module in sample["modules"]
                             if str(module_type(module)).lower() != "command"]
    with tempfile.TemporaryDirectory() as folder:
        config = Path(folder) / "config.jsonc"
        config.write_text(json.dumps(sample, ensure_ascii=False))
        output = DESKTOP["run"](binary, "--config", str(config), "--pipe", "true")
    return re.sub(r"\x1b\[[0-?]*[ -/]*[@-~]", "", output)


LOGOS = Path(__file__).resolve().parent.parent / "assets/fastfetch"
LOGO_PRESETS = {"cover": "cover.png", "banana": "banana.jpeg",
                "needy-girl": "needy-girl.webp", "photo": "photo.jpg"}


def save_document(document, source):
    CONFIG.parent.mkdir(parents=True, exist_ok=True)
    backup = CONFIG.with_name("config.jsonc.visage-backup")
    if source is not None and not backup.exists():
        DESKTOP["atomic_write"](backup, source)
    saved = json.dumps(document, indent=4, ensure_ascii=False) + "\n"
    DESKTOP["atomic_write"](CONFIG, saved)
    return version(saved)


def logo_status(document):
    logo = document.get("logo")
    if isinstance(logo, dict) and isinstance(path := logo.get("source"), str):
        image = Path(path)
        if image.parent == CONFIG.parent / "logos" and image.name.startswith("visage-"):
            return {"active": image.name.split("--", 1)[0].removeprefix("visage-"), "source": path}
    return {"active": "", "source": ""}


def set_logo(action, value):
    from PIL import Image, ImageOps, UnidentifiedImageError
    if action == "logo-preset":
        if value not in LOGO_PRESETS:
            raise ValueError("Неизвестная картинка Fastfetch")
        origin, name = LOGOS / LOGO_PRESETS[value], value
    else:
        origin, name = Path(value), "custom"

    if not origin.is_file() or origin.stat().st_size > 24 * 1024 * 1024:
        raise ValueError("Выберите изображение размером до 24 МБ")
    try:
        with Image.open(origin) as image:
            if image.width * image.height > 30_000_000:
                raise ValueError("Слишком большое разрешение изображения")
            selected = ImageOps.exif_transpose(image)
            selected.thumbnail((1200, 1200), Image.Resampling.LANCZOS)
            columns_per_row = 2 * selected.width / selected.height
            columns = max(1, min(28, round(16 * columns_per_row)))
            rows = max(1, min(16, round(columns / columns_per_row)))
            output = io.BytesIO()
            selected.convert("RGBA").save(output, "PNG")
            data = output.getvalue()
    except (UnidentifiedImageError, Image.DecompressionBombError, OSError) as error:
        raise ValueError("Не удалось открыть изображение") from error

    folder = CONFIG.parent / "logos"
    folder.mkdir(parents=True, exist_ok=True)
    digest = hashlib.sha256(data).hexdigest()[:12]
    destination = folder / f"visage-{name}--{digest}.png"
    if not destination.exists():
        with tempfile.NamedTemporaryFile(dir=folder, delete=False) as staged:
            temporary = Path(staged.name)
            try:
                staged.write(data)
                staged.flush()
                temporary.replace(destination)
            finally:
                temporary.unlink(missing_ok=True)

    with CONFIG.with_name(".visage.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        source = CONFIG.read_text() if CONFIG.exists() else None
        document = parse_jsonc(source) if source is not None else DEFAULT.copy()
        document["logo"] = {"type": "kitty-direct", "source": str(destination),
                            "width": columns, "height": rows, "padding": {"right": 3}}
        save_document(document, source)
    return logo_status(document)


def downloaded_logos():
    data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    paths = [(p, p.stem.removeprefix("visage-")) for p in sorted((data / "fastfetch/presets").glob("visage-*.jsonc"))]
    paths += [(p, p.parent.name) for p in sorted((data / "visage-store/fastfetch").glob("*/config.jsonc"))]
    logos = []
    for path, name in paths:
        try:
            logo = parse_jsonc(path.read_text()).get("logo", {"type": "auto"})
            if isinstance(logo, dict):
                if str(logo.get("type", "")).lower() == "command-raw":
                    continue
                if isinstance(source := logo.get("source"), str) and path.name == "config.jsonc":
                    relative = source.split(f"ryoku/fastfetch/{name}/", 1)[-1]
                    candidate = (path.parent / relative).resolve()
                    if candidate.is_relative_to(path.parent.resolve()) and candidate.is_file():
                        logo["source"] = str(candidate)
            logos.append({"id": str(path), "label": name.replace("-", " ").title(), "logo": logo})
        except (ValueError, OSError):
            continue
    return logos


def settings(action="status", encoded="", expected=""):
    binary = shutil.which("fastfetch")
    if not binary:
        raise RuntimeError("Fastfetch не установлен")
    if action in ("logo-preset", "logo-file"):
        return set_logo(action, encoded)
    if action == "logo-status":
        return logo_status(parse_jsonc(CONFIG.read_text()) if CONFIG.exists() else DEFAULT)
    if action == "status":
        source = CONFIG.read_text() if CONFIG.exists() else None
        document = parse_jsonc(source) if source is not None else DEFAULT
        inherited = []
        if "modules" not in document:
            with tempfile.TemporaryDirectory() as folder:
                generated = Path(folder) / "default.jsonc"
                DESKTOP["run"](binary, "--gen-config", str(generated))
                inherited = parse_jsonc(generated.read_text())["modules"]
        return {"document": document, "version": version(source), "inheritedModules": inherited, "logos": downloaded_logos()}
    if action not in ("preview", "save"):
        raise ValueError("Unknown Fastfetch action")

    document = parse_jsonc(encoded)
    output = preview(binary, document)
    if action == "preview":
        return {"preview": output}
    CONFIG.parent.mkdir(parents=True, exist_ok=True)
    with CONFIG.with_name(".visage.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        source = CONFIG.read_text() if CONFIG.exists() else None
        if version(source) != expected:
            raise RuntimeError("Файл Fastfetch изменился. Откройте конфигурацию заново.")
        saved_version = save_document(document, source)
    return {"preview": output, "version": saved_version}


if __name__ == "__main__":
    try:
        _, operation, *args = sys.argv
        if operation != "fastfetch":
            raise ValueError("Unknown settings operation")
        print(json.dumps(settings(*args), ensure_ascii=False))
    except Exception as error:
        print(error, file=sys.stderr)
        sys.exit(1)
