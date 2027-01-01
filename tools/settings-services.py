"""NetworkManager, Niri outputs and XDG autostart operations for visage-core."""
import configparser
import json
import os
from pathlib import Path
import re
import runpy
import shutil
import subprocess
import sys
import threading
import time
import uuid

DESKTOP = runpy.run_path(str(Path(__file__).with_name("desktop-settings.py")))
RUN = DESKTOP["run"]
CONFIG = DESKTOP["CONFIG"]


def nm(*args, secret=None):
    process = subprocess.run(["nmcli", *args], input=secret, encoding="utf-8",
                             capture_output=True, timeout=22,
                             env={**os.environ, "LC_ALL": "C"})
    if process.returncode:
        raise RuntimeError(process.stderr.strip() or "NetworkManager request failed")
    return process.stdout.splitlines()


def split_nm(line):
    fields, current, escaped = [], [], False
    for char in line:
        if escaped:
            current.append(char)
            escaped = False
        elif char == "\\":
            escaped = True
        elif char == ":":
            fields.append("".join(current))
            current = []
        else:
            current.append(char)
    return fields + ["".join(current)]


def network(action="status", identifier="", secret=""):
    if not shutil.which("nmcli"):
        return {"available": False, "devices": [], "wifi": [], "profiles": []}
    if action == "connect":
        if not re.fullmatch(r"(?:[0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}", identifier) or "\n" in secret or "\r" in secret:
            raise ValueError("Invalid Wi-Fi access point or password")
        if secret:
            try:
                nm("--ask", "--wait", "20", "device", "wifi", "connect", identifier, secret=secret + "\n")
            except RuntimeError as error:
                raise RuntimeError(str(error).replace(secret, "[redacted]")) from None
        else:
            nm("--wait", "20", "device", "wifi", "connect", identifier)
    elif action in ("activate", "remove"):
        uuid.UUID(identifier)
        nm("connection", "up" if action == "activate" else "delete", "uuid", identifier)
    elif action == "disconnect":
        nm("device", "disconnect", identifier)
    elif action not in ("status", "scan"):
        raise ValueError("Unknown network action")
    devices = [dict(zip(("id", "type", "state"), split_nm(line)))
               for line in nm("-t", "-f", "DEVICE,TYPE,STATE", "device", "status")]
    profiles = [dict(zip(("name", "id", "type"), split_nm(line)))
                for line in nm("-t", "-f", "NAME,UUID,TYPE", "connection", "show")]
    wifi = []
    if any(device.get("type") == "wifi" for device in devices):
        wifi = [dict(zip(("active", "id", "name", "strength", "security"), split_nm(line)))
                for line in nm("-t", "-f", "IN-USE,BSSID,SSID,SIGNAL,SECURITY", "device", "wifi", "list",
                               "--rescan", "yes" if action == "scan" else "no")]
    return {"available": True, "devices": devices, "profiles": profiles, "wifi": wifi}


AUTOSTART = CONFIG / "autostart"


def launch_entries():
    paths = [Path(path) / "autostart" for path in os.environ.get("XDG_CONFIG_DIRS", "/etc/xdg").split(":")]
    entries = {}
    for location in [*reversed(paths), AUTOSTART]:
        for path in sorted(location.glob("*.desktop")):
            config = configparser.ConfigParser(interpolation=None, strict=False)
            config.optionxform = str
            try:
                config.read(path, encoding="utf-8")
                entry = config["Desktop Entry"]
                entries[path.name] = (path, entry)
            except (KeyError, ValueError, configparser.Error):
                continue
    return entries


def autostart(action="list", identifier="", command=""):
    AUTOSTART.mkdir(parents=True, exist_ok=True)
    entries = launch_entries()
    if action == "add-app":
        from gi.repository import GioUnix
        app = GioUnix.DesktopAppInfo.new(identifier if identifier.endswith(".desktop") else identifier + ".desktop")
        if app is None or not app.should_show():
            raise ValueError("Desktop entry is unavailable")
        filename = Path(app.get_filename())
        target = AUTOSTART / filename.name
        if target.is_file():
            raise ValueError("This application already has a user autostart entry")
        DESKTOP["atomic_write"](target, filename.read_text())
    elif action == "add":
        if not identifier.strip() or not command.strip() or any(c in identifier + command for c in "\r\n\0"):
            raise ValueError("A single-line name and command are required")
        target = AUTOSTART / f"visage-{uuid.uuid4().hex}.desktop"
        DESKTOP["atomic_write"](target, f"[Desktop Entry]\nType=Application\nName={identifier}\nExec={command}\n")
    elif action in ("toggle", "remove"):
        path, entry = entries[identifier]
        if action == "remove":
            if path.parent != AUTOSTART:
                raise ValueError("Only user entries can be removed")
            path.unlink()
        else:
            value = "false" if entry.get("Hidden", "false") == "true" else "true"
            text = path.read_text()
            if re.search(r"(?m)^Hidden=", text):
                text = re.sub(r"(?m)^Hidden=.*$", f"Hidden={value}", text)
            else:
                text = text.replace("[Desktop Entry]", f"[Desktop Entry]\nHidden={value}", 1)
            DESKTOP["atomic_write"](AUTOSTART / path.name, text)
    elif action != "list":
        raise ValueError("Unknown startup action")
    return [{"id": name, "name": entry.get("Name", name), "enabled": entry.get("Hidden") != "true",
             "user": path.parent == AUTOSTART}
            for name, (path, entry) in launch_entries().items()]


OUTPUT_LOCK = threading.RLock()
PENDING = None
PREVIEW_FILE = Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp") / "visage-display-preview.json"


def forget_preview():
    if os.environ.get("XDG_RUNTIME_DIR"):
        PREVIEW_FILE.unlink(missing_ok=True)


def recover_output():
    if not os.environ.get("XDG_RUNTIME_DIR") or not PREVIEW_FILE.is_file():
        return
    previous = json.loads(PREVIEW_FILE.read_text())
    if previous.get("socket") == os.environ.get("NIRI_SOCKET"):
        restore_preview(previous)
    forget_preview()


def output_list():
    return list(json.loads(RUN("niri", "msg", "--json", "outputs")).values())


def native_output(name, action, *args):
    RUN("niri", "msg", "output", name, action, *args)


def mode_text(mode):
    return f'{mode["width"]}x{mode["height"]}@{mode["refresh_rate"] / 1000:.3f}'


def restore(output):
    name, logical = output["name"], output.get("logical")
    if logical is None:
        native_output(name, "off")
        return
    native_output(name, "on")
    index = output.get("current_mode")
    if index is not None:
        native_output(name, "mode", mode_text(output["modes"][index]))
    native_output(name, "scale", str(logical["scale"]))
    transform = logical["transform"].lower().lstrip("_").replace("_", "-")
    native_output(name, "transform", transform)
    native_output(name, "position", "set", "--", str(logical["x"]), str(logical["y"]))


def restore_preview(snapshot):
    if "positions" not in snapshot:
        restore(snapshot["output"])
        return
    connected = {output["name"] for output in output_list() if output.get("logical")}
    for name, position in snapshot["positions"].items():
        if name in connected:
            native_output(name, "position", "set", "--", *map(str, position))


def rollback_output():
    global PENDING
    with OUTPUT_LOCK:
        if PENDING:
            old, _, timer = PENDING
            timer.cancel()
            PENDING = None
            restore_preview(old)
            forget_preview()


def persist_outputs(outputs):
    config_path = DESKTOP["NIRI"]
    target = config_path.with_name("visage-outputs.kdl")
    config = config_path.read_text()
    if f'include "{target.name}"' not in config:
        raise RuntimeError("The Niri configuration does not include visage-outputs.kdl")
    blocks = {}
    if target.is_file():
        first = target.read_text().splitlines()
        if first and first[0].startswith("// Visage outputs: "):
            blocks = json.loads(first[0][len("// Visage outputs: "):])
    for output in outputs:
        name, logical = output["name"], output.get("logical")
        if logical is None:
            blocks[name] = "    off\n"
        else:
            index = output.get("current_mode")
            mode = f'    mode "{mode_text(output["modes"][index])}"\n' if index is not None else ""
            transform = logical["transform"].lower().lstrip("_").replace("_", "-")
            blocks[name] = (mode + f'    scale {logical["scale"]}\n    transform "{transform}"\n'
                            f'    position x={logical["x"]} y={logical["y"]}\n')
    content = "// Visage outputs: " + json.dumps(blocks) + "\n"
    content += "".join(f"output {json.dumps(name)} {{\n{block}}}\n" for name, block in blocks.items())
    DESKTOP["write_niri_include"](target, config, content)

def output_positions(outputs):
    return {output["name"]: [output["logical"]["x"], output["logical"]["y"]]
            for output in outputs if output.get("logical")}


def preview_layout(current, encoded):
    positions = json.loads(encoded)
    active = {output["name"]: output["logical"] for output in current if output.get("logical")}
    if not isinstance(positions, dict) or positions.keys() != active.keys():
        raise ValueError("Monitor configuration changed. Refresh the monitor list.")

    rectangles = []
    for name, position in positions.items():
        if (not isinstance(position, list) or len(position) != 2
                or any(type(value) is not int or abs(value) > 20000 for value in position)):
            raise ValueError("Output position is out of range")
        x, y = position
        right, bottom = x + active[name]["width"], y + active[name]["height"]
        if any(x < r and right > l and y < b and bottom > t for l, t, r, b in rectangles):
            raise ValueError("Monitors cannot overlap.")
        rectangles.append((x, y, right, bottom))

    original = output_positions(current)
    if positions == original:
        return

    def apply():
        for name, position in positions.items():
            if original[name] != position:
                native_output(name, "position", "set", "--", *map(str, position))
        if output_positions(output_list()) != positions:
            raise RuntimeError("Niri did not apply the requested monitor layout.")

    start_output_preview({"positions": original}, apply)


def start_output_preview(snapshot, apply):
    global PENDING
    if PENDING:
        raise ValueError("Confirm or revert the current display preview first")
    timer = threading.Timer(15, rollback_output)
    timer.daemon = True
    if os.environ.get("XDG_RUNTIME_DIR"):
        DESKTOP["atomic_write"](PREVIEW_FILE, json.dumps({"socket": os.environ.get("NIRI_SOCKET"), **snapshot}))
    try:
        apply()
    except Exception:
        restore_preview(snapshot)
        forget_preview()
        raise
    PENDING = (snapshot, int((time.time() + 15) * 1000), timer)
    timer.start()


def outputs(action="list", name="", operation="", *args):
    global PENDING
    with OUTPUT_LOCK:
        current = output_list()
        if action == "preview":
            old = next((item for item in current if item["name"] == name), None)
            if old is None:
                raise ValueError("Monitor configuration changed. Refresh the monitor list.")
            expected = {"mode": 1, "scale": 1, "transform": 1, "position": 2, "on": 0, "off": 0}
            if operation not in expected or len(args) != expected[operation]:
                raise ValueError("Invalid output operation")
            if operation == "off" and old.get("logical") is not None and sum(item.get("logical") is not None for item in current) <= 1:
                raise ValueError("The last enabled screen cannot be turned off")
            if operation == "mode" and args[0] not in [mode_text(mode) for mode in old["modes"]]:
                raise ValueError("The display does not advertise that mode")
            if operation == "scale" and not 0.5 <= float(args[0]) <= 4:
                raise ValueError("Unsupported output scale")
            if operation == "transform" and args[0] not in {
                    "normal", "90", "180", "270", "flipped", "flipped-90", "flipped-180", "flipped-270"}:
                raise ValueError("Unsupported output orientation")
            if operation == "position":
                position = list(map(int, args))
                if any(abs(coordinate) > 20000 for coordinate in position):
                    raise ValueError("Output position is out of range")
                args = ("set", "--", *map(str, position))
            start_output_preview({"output": old}, lambda: native_output(name, operation, *args))
        elif action == "preview-layout":
            preview_layout(current, name)
        elif action == "confirm":
            if PENDING:
                snapshot, _, timer = PENDING
                names = snapshot["positions"].keys() if "positions" in snapshot else [snapshot["output"]["name"]]
                updated = [item for item in current if item["name"] in names]
                if len(updated) != len(names):
                    raise ValueError("Monitor configuration changed. Refresh the monitor list.")
                persist_outputs(updated)
                timer.cancel()
                PENDING = None
                forget_preview()
        elif action == "revert":
            rollback_output()
        elif action != "list":
            raise ValueError("Unknown display action")
        if action in ("preview", "preview-layout", "revert"):
            current = output_list()
        for output in current:
            output["modeLabels"] = [mode_text(mode) for mode in output["modes"]]
        return {"outputs": current, "deadline": PENDING[1] if PENDING else 0}


def touchpad(action="list", *args):
    niri = DESKTOP["NIRI"]
    config = niri.read_text()
    file = niri.with_name("visage-input.kdl")
    if f'include "{file.name}"' not in config:
        raise RuntimeError("The Niri configuration does not include visage-input.kdl")
    prefix = "// Visage input: "
    values = {"tap": True, "natural": True, "speed": 0, "delay": 600, "rate": 25, "numlock": True}
    if file.is_file():
        lines = file.read_text().splitlines()
        if lines and lines[0].startswith(prefix):
            values.update(json.loads(lines[0][len(prefix):]))
    if action == "set":
        tap, natural, speed, delay, rate, numlock = map(int, args)
        if not (tap in (0, 1) and natural in (0, 1) and numlock in (0, 1)
                and -100 <= speed <= 100 and 100 <= delay <= 2000 and 1 <= rate <= 100):
            raise ValueError("Invalid input settings")
        values.update(tap=bool(tap), natural=bool(natural), speed=speed, delay=delay, rate=rate, numlock=bool(numlock))
    elif action not in ("list", "reset"):
        raise ValueError("Unknown input action")
    if action == "reset":
        values = {"tap": True, "natural": True, "speed": 0, "delay": 600, "rate": 25, "numlock": True}
    if action in ("set", "reset"):
        content = prefix + json.dumps(values) + "\ninput {\n    keyboard {\n"
        content += f'        repeat-delay {values["delay"]}\n        repeat-rate {values["rate"]}\n'
        content += "        numlock\n" if values["numlock"] else ""
        content += "    }\n    touchpad {\n"
        content += "        tap\n" if values["tap"] else ""
        content += "        natural-scroll\n" if values["natural"] else ""
        content += f'        accel-speed {values["speed"] / 100:.2f}\n    }}\n}}\n'
        DESKTOP["write_niri_include"](file, config, content)
    return values


def shortcut_key(value):
    segments = value.casefold().split("+")
    aliases = {"control": "ctrl", "win": "super", "mod": "super"}
    return "+".join(sorted(aliases.get(key, key) for key in segments[:-1]) + [segments[-1]])


def shortcuts(action="list", key="", command=""):
    niri = DESKTOP["NIRI"]
    config = niri.read_text()
    file = niri.with_name("visage-shortcuts.kdl")
    if f'include "{file.name}"' not in config:
        raise RuntimeError("The Niri configuration does not include visage-shortcuts.kdl")
    current = {}
    prefix = "// Visage shortcuts: "
    if file.is_file():
        lines = file.read_text().splitlines()
        if lines and lines[0].startswith(prefix):
            current = json.loads(lines[0][len(prefix):])
    def existing(source):
        entries = re.findall(r'^\s*([A-Za-z0-9_]+(?:\+[A-Za-z0-9_]+)*)\s+(?:[^{}\n]*)\{\s*([^{}\n]+)', source, re.M)
        return {name: body.rstrip("; ").strip() for name, body in entries
                if "+" in name or name in ("Print", "Escape") or name.startswith("XF86")}
    builtin = existing(config)
    for item in niri.parent.glob("visage-*.kdl"):
        if item != file:
            builtin.update(existing(item.read_text()))
    if action == "add":
        if not re.fullmatch(r"(?:[A-Za-z0-9_]+\+){0,4}[A-Za-z0-9_]+", key) or not command.strip() or "\0" in command or "\n" in command:
            raise ValueError("Invalid shortcut or command")
        if shortcut_key(key) in {shortcut_key(name) for name in builtin}:
            raise ValueError("Shortcut conflicts with an existing Niri binding")
        for name in list(current):
            if shortcut_key(key) == shortcut_key(name):
                del current[name]
        current[key] = command
    elif action == "remove":
        current.pop(key, None)
    elif action == "reset":
        current.clear()
    elif action != "list":
        raise ValueError("Unknown shortcut action")
    if action != "list":
        result = prefix + json.dumps(current) + "\nbinds {\n"
        result += "".join(f"    {name} {{ spawn-sh {json.dumps(text, ensure_ascii=False)}; }}\n"
                          for name, text in current.items())
        DESKTOP["write_niri_include"](file, config, result + "}\n")
    return [{"key": name, "command": text, "user": name in current}
            for name, text in {**current, **builtin}.items()]


def extensions():
    root = CONFIG / "my-de/plugins"
    items = []
    for path in sorted(root.glob("*/manifest.json")):
        try:
            manifest = json.loads(path.read_text())
            if not isinstance(manifest, dict):
                continue
            items.append({"name": str(manifest.get("name", path.parent.name)), "version": str(manifest.get("version", "")),
                          "permissions": [str(value) for value in manifest.get("permissions", [])
                                          if isinstance(value, str)]})
        except (OSError, ValueError, TypeError):
            continue
    return items


def window_rules(encoded):
    rules = json.loads(encoded)
    if not isinstance(rules, list) or len(rules) > 128:
        raise ValueError("Invalid window rules")
    niri = DESKTOP["NIRI"]
    target = niri.with_name("my-de-rules.kdl")
    config = niri.read_text()
    if f'include "{target.name}"' not in config:
        raise RuntimeError("The Niri configuration does not include my-de-rules.kdl")
    result = "// Generated by Visage Core.\n"
    for item in rules:
        name = item.get("appId", "")
        width = item.get("proportion")
        if not isinstance(name, str) or not 0 < len(name) <= 160 or not name.isprintable():
            raise ValueError("Invalid application ID")
        if type(width) not in (float, int) or not 0.1 <= width <= 1:
            raise ValueError("Window width must be between 10% and 100%")
        pattern = json.dumps("^" + re.escape(name) + "$", ensure_ascii=False)
        result += f"window-rule {{\n    match app-id={pattern}\n    default-column-width {{ proportion {width:.2f}; }}\n"
        if item.get("floating"):
            result += "    open-floating true\n"
        result += "}\n"
    DESKTOP["write_niri_include"](target, config, result)
    return rules


def power_profiles(profile=None):
    if not shutil.which("powerprofilesctl"):
        return {"available": False, "current": "", "profiles": []}
    profiles = re.findall(r"(?m)^\s*\*?\s*(performance|balanced|power-saver):",
                          RUN("powerprofilesctl", "list"))
    if profile is not None:
        if profile not in profiles:
            raise ValueError("Power profile unavailable")
        RUN("powerprofilesctl", "set", profile)
    return {"available": True, "current": RUN("powerprofilesctl", "get"), "profiles": profiles}


if __name__ == "__main__":
    try:
        method, *args = sys.argv[1:]
        if method == "power-profiles" and len(args) <= 1:
            result = power_profiles(*args)
        elif method == "network" and 1 <= len(args) <= 2:
            secret = json.loads(sys.stdin.readline(1024)) if args[0] == "connect" else ""
            if not isinstance(secret, str):
                raise ValueError("Invalid Wi-Fi password")
            action, *identifiers = args
            result = network(action, identifiers[0] if identifiers else "", secret)
        else:
            raise ValueError("Invalid settings command")
        print(json.dumps(result))
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
        sys.exit(str(error))
