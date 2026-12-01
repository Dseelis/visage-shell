"""A local wallpaper endpoint for Ryoku's original Qt picker."""

import colorsys
import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import subprocess
import sys
import tempfile

try:
    from PIL import Image
except ImportError:
    Image = None

STILLS = {".avif", ".bmp", ".gif", ".jpeg", ".jpg", ".jxl", ".png", ".webp"}
VIDEOS = {".mp4", ".webm", ".m4v", ".mov", ".mkv", ".avi", ".wmv"}
WORKSHOP = Path("steamapps/workshop/content/431960")
TRANSITION_DIR = Path(__file__).resolve().parent.parent / "modules/ryoku/wallpaper/skwd"


def read_json(path, fallback):
    try:
        return json.loads(path.read_text(encoding="utf-8-sig"))
    except (OSError, ValueError):
        return fallback


def write_json(path, value):
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as temp:
        temporary = Path(temp.name)
        try:
            json.dump(value, temp, ensure_ascii=False)
            temp.flush()
            temporary.replace(path)
        finally:
            temporary.unlink(missing_ok=True)


def image_pixels(path):
    if Image is not None:
        try:
            with Image.open(path) as image:
                image.draft("RGB", (96, 96))
                image.thumbnail((96, 96))
                return image.convert("RGBA").tobytes()
        except (OSError, ValueError, Image.DecompressionBombError):
            pass
    try:
        return subprocess.check_output(
            ["magick", str(path) + "[0]", "-thumbnail", "96x96>", "-colorspace",
             "sRGB", "-alpha", "on", "-depth", "8", "RGBA:-"],
            stderr=subprocess.DEVNULL, timeout=8,
        )
    except (OSError, subprocess.SubprocessError):
        return b""


def image_colors(path):
    rgba = image_pixels(path)
    if not rgba:
        return None
    pixels = iter(rgba)
    counts = [0] * 12
    meaningful = 0
    for red, green, blue, alpha in zip(pixels, pixels, pixels, pixels):
        if alpha < 128:
            continue
        hue, lightness, saturation = colorsys.rgb_to_hls(red / 255, green / 255, blue / 255)
        if not 0.06 <= lightness <= 0.94:
            continue
        meaningful += 1
        if saturation < 0.18:
            continue
        angle = int(hue * 360 + 0.5) % 360
        if angle < 25 or angle >= 355:
            bucket = 0
        elif angle >= 320:
            bucket = 11
        elif angle >= 295:
            bucket = 10
        else:
            bucket = (angle - 25) // 30 + 1
        counts[bucket] += 1

    chromatic = sum(counts)
    richness = round(chromatic ** 2 * 100 / sum(n ** 2 for n in counts)) if chromatic else 0
    if not meaningful or chromatic * 20 < meaningful:
        return {"hue": 99, "sat": 0, "richness": richness}
    best = max(range(len(counts)), key=counts.__getitem__)
    return {"hue": best, "sat": max(10, round(counts[best] * 100 / meaningful)), "richness": richness}


def steam_workshop_dirs(steam, workshop):
    if workshop:
        return [Path(workshop).expanduser()]
    home = Path.home()
    data = Path(os.environ.get("XDG_DATA_HOME") or home / ".local/share")
    clients = [Path(steam).expanduser()] if steam else [
        data / "Steam", home / ".steam/steam", home / ".steam/debian-installation",
        home / ".var/app/com.valvesoftware.Steam/data/Steam",
        home / ".var/app/com.valvesoftware.Steam/.local/share/Steam",
        home / "snap/steam/common/.local/share/Steam",
    ]
    libraries = dict.fromkeys(clients)
    for client in clients:
        for manifest in (client / "steamapps/libraryfolders.vdf", client / "config/libraryfolders.vdf"):
            try:
                content = manifest.read_text(encoding="utf-8", errors="replace")
            except OSError:
                continue
            for value in re.findall(r'^\s*"path"\s+"((?:[^"\\]|\\.)+)"', content, re.MULTILINE):
                path = Path(value.replace(r"\\", "\\").replace(r'\"', '"'))
                if path.is_absolute():
                    libraries[path] = None
    return [library / WORKSHOP for library in libraries]


def project_file(directory, value, suffixes):
    if not isinstance(value, str) or not value:
        return None
    relative = Path(value.replace("\\", "/"))
    if relative.is_absolute() or relative.suffix.lower() not in suffixes:
        return None
    try:
        path = (directory / relative).resolve(strict=True)
        if path.is_relative_to(directory) and path.is_file():
            return path
    except (OSError, ValueError, RuntimeError):
        pass
    return None


class PickerBackend:
    def __init__(self, root, schema, context):
        self.root = root
        self.schema = {item["key"]: item for item in schema}
        if "playback.fullscreen" in self.schema:
            self.schema["playback.fullscreen"] = {**self.schema["playback.fullscreen"], "default": True}
        self.original = context.get("wallpaper", {})
        self.directory = self.original.get("directory", "")
        self.outputs = {item["name"]: item for item in context.get("outputs", [])}
        self.workspaces = context.get("workspaces", [])
        self.focused = context.get("focused", "") or next(iter(self.outputs), "")
        self.state = read_json(root / "state.json", {})
        self.settings = self.state.setdefault("settings", {})
        self.favourites = self.state.setdefault("favourites", {})
        self.applied = self.state.setdefault("applied", {"default": "", "outputs": {}})
        self.applied.setdefault("workspaces", {})
        self.videos = self.state.setdefault("videos", {})
        self.preview = None
        self.revision = secrets.randbelow(2**28)
        self.events = []
        self.rows = {}
        self.workshop = {}
        self.scan()
        self.scan_workshop()
        self.publish()

    def save(self):
        write_json(self.root / "state.json", self.state)

    def setting(self, key, default=None):
        return self.settings.get(key, self.schema.get(key, {}).get("default", default))

    def scan(self):
        roots = [Path(self.directory).expanduser()] if self.directory else [Path.home() / "Pictures"]
        original = self.original.get("path", "")
        paths = [Path(original)] if original else []
        if self.applied["default"]:
            paths.append(Path(self.applied["default"]))
        paths.extend(Path(s) for s in self.applied["outputs"].values())
        paths.extend(Path(path) for scopes in self.applied["workspaces"].values() for path in scopes.values())
        for root in roots:
            if root.is_dir():
                paths.extend(p for p in root.rglob("*") if p.suffix.lower() in STILLS)
        rows = {}
        cache_path = self.root / "colors-v1.json"
        cache = read_json(cache_path, {})
        colors = {}
        for path in sorted(set(paths)):
            if path.suffix.lower() not in STILLS:
                continue
            try:
                if not path.is_file():
                    continue
                spec = path.stat()
                path = path.resolve(strict=True)
            except OSError:
                continue
            key = hashlib.sha256(os.fsencode(path)).hexdigest()[:24]
            stamp = [spec.st_mtime_ns, spec.st_size]
            cached = cache.get(key, {})
            palette = cached["palette"] if cached.get("stamp") == stamp else image_colors(path)
            if palette is not None:
                colors[key] = {"stamp": stamp, "palette": palette}
            rows[key] = {
                "key": key, "name": path.name, "title": path.stem, "type": "static",
                "path": str(path), "thumb": str(path), "thumb_sm": str(path),
                "filesize": spec.st_size, "mtime": int(spec.st_mtime),
                "favourite": int(bool(self.favourites.get(key))),
                **(palette or {}),
            }
        self.rows = rows
        if colors != cache:
            write_json(cache_path, colors)

    def scan_workshop(self):
        self.workshop = {}
        if not self.setting("features.steam", True):
            return
        roots = steam_workshop_dirs(self.setting("paths.steam", ""), self.setting("paths.steamWorkshop", ""))
        for root in roots:
            try:
                directories = sorted(root.iterdir())
            except OSError:
                continue
            for directory in directories:
                if not directory.name.isascii() or not directory.name.isdecimal() or not directory.is_dir():
                    continue
                key = "we:" + directory.name
                if key in self.workshop:
                    continue
                project = read_json(directory / "project.json", None)
                if not isinstance(project, dict) or str(project.get("type")).lower() != "video":
                    continue
                try:
                    resolved = directory.resolve(strict=True)
                except (OSError, RuntimeError):
                    continue
                video = project_file(resolved, project.get("file"), VIDEOS)
                if video is None:
                    continue
                try:
                    spec = video.stat()
                except OSError:
                    continue
                preview = project_file(resolved, project.get("preview"), STILLS)
                if preview is None:
                    for filename in ("preview.jpg", "preview.png", "preview.gif", "preview.webp"):
                        preview = project_file(resolved, filename, STILLS)
                        if preview:
                            break
                title = project.get("title")
                if not isinstance(title, str) or not title.strip():
                    title = directory.name
                poster = str(preview) if preview else ""
                palette = image_colors(preview) if preview else None
                self.workshop[key] = {
                    "key": key, "name": title, "title": title, "type": "we",
                    "we_id": directory.name, "we_type": "video", "path": str(resolved),
                    "thumb": poster, "thumb_sm": poster, "preview": poster,
                    "video_file": str(video), "video_prev": str(video),
                    "filesize": spec.st_size, "mtime": int(spec.st_mtime),
                    "favourite": int(bool(self.favourites.get(key))),
                    **(palette or {}),
                }

    def entry(self, params):
        if params.get("type") == "we":
            we_id = str(params.get("we_id") or "")
            key = we_id if we_id.startswith("we:") else "we:" + we_id
            if key in self.workshop:
                return self.workshop[key]
        key = params.get("key")
        if key in self.workshop:
            return self.workshop[key]
        if key in self.rows:
            return self.rows[key]
        path = params.get("path")
        for row in self.rows.values():
            if path == row["path"]:
                return row
        raise ValueError("Wallpaper is outside the local library")

    def targets(self, params):
        names = params.get("outputs", [])
        if params.get("screen"):
            names = [params["screen"]]
        return list(dict.fromkeys(name for name in names if name in self.outputs))

    def transition(self):
        if self.setting("transition.enabled", True) is False:
            return None
        names = sorted(f.name.removesuffix(".frag.qsb") for f in TRANSITION_DIR.glob("*.frag.qsb"))
        shader = self.setting("transition.shader", "random")
        if shader == "random" and names:
            shader = secrets.choice(names)
        return {"shader": shader, "durationMs": self.setting("transition.durationMs", 900)} if shader in names else None

    def frame_entry(self, path, preview=False, video=None):
        fit = {"contain": "Contain", "fill": "Fill"}.get(self.original.get("fit"), "Cover")
        frame = {"path": path, "revision": self.revision, "fit": fit,
                 "transition": self.transition(), "preview": preview}
        video = video if preview else self.videos.get(path)
        if video is not None:
            frame.update(videoPath=path, posterPath=video["posterPath"])
        return frame

    def current_for_output(self, output):
        workspace = next((w for w in self.workspaces if w.get("output") == output and w.get("active")), {})
        key = workspace.get("name") or workspace.get("id")
        return (self.applied["workspaces"].get(output, {}).get(key)
                or self.applied["outputs"].get(output)
                or self.applied["default"])

    def output_entry(self, name, output):
        path = self.current_for_output(name)
        video = self.videos.get(path)
        entry = {"type": "static", "path": path, "width": output.get("width"), "height": output.get("height")}
        if video is not None:
            entry.update(type="video", we_id=video["weId"], mute=self.setting("wallpaperMute", True),
                         volume=self.setting("wallpaperVolume", 100))
        return entry

    def publish(self):
        self.revision += 1
        frame = {
            "default": self.frame_entry(self.applied["default"]),
            "outputs": {name: self.frame_entry(self.current_for_output(name)) for name in self.outputs},
        }
        if self.preview:
            path, names, video = self.preview
            if names:
                for name in names:
                    frame["outputs"][name] = self.frame_entry(path, True, video)
            else:
                frame["default"] = self.frame_entry(path, True, video)
                frame["outputs"] = {}
        write_json(self.root / "wallpaper.json", frame)

    def broadcast(self, event, data):
        self.events.append({"event": event, "data": data})

    def settings_changed(self, changes):
        self.save()
        self.broadcast("ryogami.settings.changed", {"values": changes})
        if changes.keys() & {"features.steam", "paths.steam", "paths.steamWorkshop"}:
            self.scan_workshop()
            self.broadcast("ryogami.workshop.changed", {})

    def change_settings(self, changes):
        for key, value in changes.items():
            spec = self.schema.get(key)
            if spec is None:
                raise ValueError(f"Unknown setting: {key}")
            kind = spec["type"]
            if kind == "bool" and type(value) is not bool:
                raise ValueError(f"Expected a toggle: {key}")
            if kind == "number" and (type(value) not in (int, float) or not spec.get("min", -1e100) <= value <= spec.get("max", 1e100)):
                raise ValueError(f"Value outside the allowed range: {key}")
            if kind == "enum" and value not in spec.get("options", []):
                raise ValueError(f"Unknown option for {key}")
            if kind == "string" and not isinstance(value, str):
                raise ValueError(f"Expected text: {key}")
        self.settings.update(changes)
        self.settings_changed(changes)
        return {"ok": True}

    def call(self, method, params):
        if method in {"subscribe", "picker.state", "palette.hover"}:
            return {"ok": True}
        if method == "status":
            return {"current_wallpaper": self.applied["default"]}
        if method == "settings.schema":
            return {"revision": 1, "keys": list(self.schema.values()), "availability": {}, "caps": {}}
        if method == "settings.get":
            keys = params.get("keys", self.settings.keys())
            return {"values": {key: self.settings[key] for key in keys if key in self.settings}}
        if method == "settings.set":
            return self.change_settings(params["values"])
        if method == "settings.reset":
            keys = params.get("keys", [])
            defaults = {key: self.schema[key].get("default") for key in keys if key in self.schema}
            for key in defaults:
                self.settings.pop(key, None)
            self.settings_changed(defaults)
            return {"ok": True}
        if method == "wm.focusedOutput":
            return {"name": self.focused}
        if method == "wall.list":
            rows = list(self.rows.values())
            if params.get("favourites"):
                rows = [row for row in rows if row["favourite"]]
            return {"count": len(rows), "wallpapers": rows}
        if method == "wall.outputs":
            return {"outputs": {name: self.output_entry(name, output) for name, output in self.outputs.items()}}
        if method == "wall.apply":
            row = self.entry(params)
            names = self.targets(params)
            path = row.get("video_file", row["path"])
            if params.get("target") == "workspace" or params.get("workspace"):
                wanted = params.get("workspace") or {}
                workspace = next((w for w in self.workspaces if w.get("id") == wanted.get("id")
                                  and w.get("output") == wanted.get("output")), None)
                if not workspace:
                    raise ValueError("That workspace is no longer available")
                key = workspace.get("name") or workspace["id"]
                self.applied["workspaces"].setdefault(workspace["output"], {})[key] = path
            elif names:
                self.applied["outputs"].update({name: path for name in names})
            else:
                self.applied.update(default=path, outputs={})
            if "video_file" in row:
                self.videos[path] = {"posterPath": row["preview"], "weId": row["we_id"]}
            assigned = {self.applied["default"], *self.applied["outputs"].values()}
            for scopes in self.applied["workspaces"].values():
                assigned.update(scopes.values())
            self.videos = self.state["videos"] = {path: video for path, video in self.videos.items() if path in assigned}
            self.preview = None
            self.save()
            self.publish()
            self.broadcast("ryogami.wall.applied", {"key": row["key"], "path": path})
            return {"applied": path}
        if method == "wall.preview":
            row = self.entry(params)
            path = row.get("video_file", row["path"])
            video = {"posterPath": row["preview"]} if "video_file" in row else None
            self.preview = path, self.targets(params), video
            self.publish()
            return {"previewing": self.preview[0]}
        if method == "wall.preview.clear":
            if self.preview:
                self.preview = None
                self.publish()
            return {"ok": True}
        if method == "wall.set_favourite":
            row = self.entry(params)
            row["favourite"] = int(bool(params.get("favourite")))
            self.favourites[row["key"]] = row["favourite"]
            self.save()
            self.broadcast("ryogami.wall.cached", row)
            return {"ok": True}
        if method == "wall.cache_rebuild":
            self.scan()
            self.scan_workshop()
            self.broadcast("ryogami.wall.scan_done", {})
            return {"ok": True}
        if method == "workshop.list":
            return {"count": len(self.workshop), "items": list(self.workshop.values())}
        if method == "playlist.list":
            return []
        if method == "task.list":
            return {"tasks": []}
        if method == "wall.rotation_status":
            return {"active": False}
        raise ValueError("This action requires the full Ryogami daemon")


def main():
    root = Path(os.environ["VISAGE_RYOGAMI_STATE"])
    schema = read_json(Path(os.environ["VISAGE_RYOGAMI_SCHEMA"]), [])
    context = json.loads(os.environ.get("VISAGE_RYOGAMI_CONTEXT", "{}"))
    backend = PickerBackend(root, schema, context)
    for line in sys.stdin:
        request = {}
        try:
            request = json.loads(line)
            result = backend.call(request["method"], request.get("params") or {})
            reply = {"id": request.get("id"), "result": result}
        except (KeyError, OSError, TypeError, ValueError) as error:
            reply = {"id": request.get("id"), "error": {"code": 1, "message": str(error)}}
        print(json.dumps(reply, ensure_ascii=False), flush=True)
        for event in backend.events:
            print(json.dumps(event, ensure_ascii=False), flush=True)
        backend.events.clear()


if __name__ == "__main__":
    main()
