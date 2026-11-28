"""Local clipboard history for visage-core, with explicit opt-in capture."""
import base64
import fcntl
import hashlib
from io import BytesIO
import json
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import sys
import time

DESKTOP = runpy.run_path(str(Path(__file__).with_name("desktop-settings.py")))
BASE = DESKTOP["CONFIG"] / "my-de"
STORE = runpy.run_path(str(Path(__file__).with_name("config-store.py")))
HISTORY = BASE / "clipboard.json"
TYPES = {"text": "text/plain;charset=utf-8", "image": "image/png"}
CAPTURE_BYTES = {"text": 2 * 1024 * 1024, "image": 16 * 1024 * 1024}
STORAGE_BYTES = 64 * 1024 * 1024
IMAGE_PIXELS = 32_000_000


def settings():
    try:
        return STORE["snapshot"]().get("clipboard", {})
    except (OSError, ValueError, AttributeError):
        return {}


def image_details(payload, convert=False):
    from PIL import Image, ImageOps

    try:
        with Image.open(BytesIO(payload)) as image:
            if image.width * image.height > IMAGE_PIXELS:
                return None
            original_format = image.format
            image = ImageOps.exif_transpose(image)
            width, height = image.size
            if convert and original_format != "PNG":
                output = BytesIO()
                mode = "RGBA" if "A" in image.getbands() or "transparency" in image.info else "RGB"
                image.convert(mode).save(output, format="PNG")
                payload = output.getvalue()
                if len(payload) > CAPTURE_BYTES["image"]:
                    return None
            image.thumbnail((144, 88))
            preview = BytesIO()
            image.convert("RGB").save(preview, format="JPEG", quality=72)
        return payload, {
            "width": width, "height": height,
            "thumbnail": "data:image/jpeg;base64," + base64.b64encode(preview.getvalue()).decode(),
        }
    except (OSError, ValueError, Image.DecompressionBombError):
        return None


def serialize(records):
    return json.dumps(records, ensure_ascii=False, separators=(",", ":")) + "\n"


def history(action="list", identifier="", payload=None):
    BASE.mkdir(parents=True, exist_ok=True)
    with HISTORY.with_suffix(".lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        options = settings()
        try:
            old = json.loads(HISTORY.read_text())
        except (OSError, ValueError):
            old = []
        now = int(time.time())
        lifetime = 86400 * min(90, max(1, int(options.get("days", 7))))
        limit = min(100, max(1, int(options.get("limit", 30))))
        records = [item for item in old if item["pinned"] or now - item["seen"] <= lifetime]
        entry = next((item for item in records if item["id"] == identifier), None)
        captured_id = None
        if action == "capture":
            if (options.get("privateMode", True) or not payload
                    or len(payload) > CAPTURE_BYTES[identifier]):
                return None
            mime = TYPES[identifier]
            details = {}
            if identifier == "image":
                result = image_details(payload, convert=True)
                if result is None:
                    return None
                payload, details = result
            captured_id = hashlib.sha256(mime.encode() + payload).hexdigest()
            previous = next((item for item in records if item["id"] == captured_id), None)
            preview = payload[:512].decode(errors="replace") if identifier == "text" else "PNG"
            item = {"id": captured_id, "mime": mime, "preview": preview,
                    "seen": now, "pinned": bool(previous and previous["pinned"]),
                    "data": base64.b64encode(payload).decode(), **details}
            records = [item] + [item for item in records if item["id"] != captured_id]
        elif action == "pin" and entry:
            entry["pinned"] = not entry["pinned"]
        elif action == "delete" and entry:
            records.remove(entry)
        elif action == "clear":
            records = []
        elif action == "copy" and entry:
            subprocess.run(["wl-copy", "--type", entry["mime"]], input=base64.b64decode(entry["data"]),
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True, timeout=8)
        elif action != "list":
            raise ValueError("Clipboard entry unavailable")

        migrated = False
        for item in records:
            if item["mime"] == TYPES["image"] and "thumbnail" not in item:
                details = image_details(base64.b64decode(item["data"]))
                if details:
                    item.update(details[1])
                    migrated = True
        pinned = [item for item in records if item["pinned"]]
        recent = [item for item in records if not item["pinned"]][:limit]
        size = 3 + sum(len(serialize(item).encode()) for item in pinned)
        records = pinned
        for item in recent:
            item_size = len(serialize(item).encode())
            if size + item_size <= STORAGE_BYTES:
                records.append(item)
                size += item_size
            elif item["id"] == captured_id:
                return None
        if action != "list" or migrated or old != records:
            DESKTOP["atomic_write"](HISTORY, serialize(records))
        return {"available": bool(shutil.which("wl-paste") and shutil.which("wl-copy")),
                "items": [{key: value for key, value in item.items() if key != "data"} for item in records]}


if __name__ == "__main__":
    if os.environ.get("CLIPBOARD_STATE") == "data" and len(sys.argv) == 2 and sys.argv[1] in TYPES:
        kind = sys.argv[1]
        maximum = CAPTURE_BYTES[kind]
        data = sys.stdin.buffer.read(maximum + 1)
        if len(data) <= maximum:
            history("capture", kind, data)
