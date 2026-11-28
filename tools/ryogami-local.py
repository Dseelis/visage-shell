"""A local wallpaper endpoint for Ryoku's original Qt picker."""

import hashlib
import json
import os
from pathlib import Path
import secrets
import sys
import tempfile

STILLS = {".avif", ".bmp", ".gif", ".jpeg", ".jpg", ".jxl", ".png", ".webp"}
TRANSITION_DIR = Path(__file__).resolve().parent.parent / "modules/ryoku/wallpaper/skwd"


def read_json(path, fallback):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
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


class PickerBackend:
    def __init__(self, root, schema, context):
        self.root = root
        self.schema = {item["key"]: item for item in schema}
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
        self.preview = None
        self.revision = secrets.randbelow(2**28)
        self.events = []
        self.rows = {}
        self.scan()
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
            rows[key] = {
                "key": key, "name": path.name, "title": path.stem, "type": "static",
                "path": str(path), "thumb": str(path), "thumb_sm": str(path),
                "filesize": spec.st_size, "mtime": int(spec.st_mtime),
                "favourite": int(bool(self.favourites.get(key))),
            }
        self.rows = rows

    def entry(self, params):
        key = params.get("key")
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

    def frame_entry(self, path, preview=False):
        fit = {"contain": "Contain", "fill": "Fill"}.get(self.original.get("fit"), "Cover")
        return {"path": path, "revision": self.revision, "fit": fit,
                "transition": self.transition(), "preview": preview}

    def current_for_output(self, output):
        workspace = next((w for w in self.workspaces if w.get("output") == output and w.get("active")), {})
        key = workspace.get("name") or workspace.get("id")
        return (self.applied["workspaces"].get(output, {}).get(key)
                or self.applied["outputs"].get(output)
                or self.applied["default"])

    def publish(self):
        self.revision += 1
        frame = {
            "default": self.frame_entry(self.applied["default"]),
            "outputs": {name: self.frame_entry(self.current_for_output(name)) for name in self.outputs},
        }
        if self.preview:
            path, names = self.preview
            if names:
                for name in names:
                    frame["outputs"][name] = self.frame_entry(path, True)
            else:
                frame["default"] = self.frame_entry(path, True)
                frame["outputs"] = {}
        write_json(self.root / "wallpaper.json", frame)

    def broadcast(self, event, data):
        self.events.append({"event": event, "data": data})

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
        self.save()
        self.broadcast("ryogami.settings.changed", {"values": changes})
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
            self.save()
            self.broadcast("ryogami.settings.changed", {"values": defaults})
            return {"ok": True}
        if method == "wm.focusedOutput":
            return {"name": self.focused}
        if method == "wall.list":
            rows = list(self.rows.values())
            if params.get("favourites"):
                rows = [row for row in rows if row["favourite"]]
            return {"count": len(rows), "wallpapers": rows}
        if method == "wall.outputs":
            return {"outputs": {name: {"type": "static", "path": self.current_for_output(name),
                                       "width": output.get("width"), "height": output.get("height")}
                                for name, output in self.outputs.items()}}
        if method == "wall.apply":
            row = self.entry(params)
            names = self.targets(params)
            path = row["path"]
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
            self.preview = None
            self.save()
            self.publish()
            self.broadcast("ryogami.wall.applied", {"key": row["key"], "path": path})
            return {"applied": path}
        if method == "wall.preview":
            self.preview = self.entry(params)["path"], self.targets(params)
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
            self.broadcast("ryogami.wall.scan_done", {})
            return {"ok": True}
        if method in {"workshop.list", "playlist.list"}:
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
