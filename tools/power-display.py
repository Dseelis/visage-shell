"""Hardware and session operations for Visage Shell settings."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

BUS = "org.freedesktop.login1"
MANAGER = "/org/freedesktop/login1"
SESSION = MANAGER + "/session/auto"


def command(*argv, data=None, timeout=8):
    result = subprocess.run(argv, input=data, capture_output=True, text=True, timeout=timeout)
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or f"{argv[0]}: {result.returncode}")
    return result.stdout.strip()


def charge(value=None):
    devices = [
        path for path in sorted(Path("/sys/class/power_supply").glob("*"))
        if (path / "charge_control_end_threshold").is_file()
        and (path / "type").read_text().strip() == "Battery"
    ]
    if not devices:
        return {"limit": None}
    target = devices[0] / "charge_control_end_threshold"
    if value is not None:
        wanted = int(value)
        if not 1 <= wanted <= 100:
            raise ValueError("Charge limit must be between 1 and 100")
        installer = Path(__file__).resolve().parents[1] / "system/charge/install.sh"
        command("/usr/bin/pkexec", "/usr/bin/bash", str(installer), str(wanted), timeout=180)
        if int(target.read_text()) != wanted:
            raise RuntimeError("The battery controller did not retain the requested limit")
    try:
        saved = int(Path("/var/lib/visage-core/charge-limit").read_text())
    except (OSError, ValueError):
        saved = None
    return {"limit": int(target.read_text()), "device": devices[0].name, "saved": saved}


def brightness(value=None, kind="backlight"):
    devices = sorted(Path("/sys/class", kind).glob("*::kbd_backlight" if kind == "leds" else "*"))
    if not devices:
        return {"percent": None, "level": None, "maximum": None}
    device = (next((path for path in devices if (path / "type").read_text().strip() == "raw"), devices[0])
              if kind == "backlight" else devices[0])
    current = device / "brightness"
    maximum = int((device / "max_brightness").read_text())
    percent = round(100 * int(current.read_text()) / maximum)
    if value is not None:
        if kind == "leds":
            target = max(0, min(maximum, int(value)))
        else:
            if value.startswith(("+", "-")):
                value = percent + int(value)
            percent = max(1, min(100, int(value)))
            target = max(1, round(percent * maximum / 100))
        command("busctl", "--system", "call", BUS, SESSION, BUS + ".Session", "SetBrightness",
                "ssu", kind, device.name, str(target))
    level = int(current.read_text())
    return {"percent": round(100 * level / maximum), "device": device.name,
            "level": level, "maximum": maximum}


def keyboard_light(value=None):
    return brightness(value, "leds")


def lid(action):
    from gi.repository import Gio, GLib

    if action not in ("ignore", "suspend", "hibernate"):
        raise ValueError("Unsupported lid action")
    bus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
    proxy = Gio.DBusProxy.new_sync(
        bus, Gio.DBusProxyFlags.NONE, None, BUS, MANAGER, BUS + ".Manager", None)

    def session_active():
        result = bus.call_sync(
            BUS, SESSION, "org.freedesktop.DBus.Properties", "Get",
            GLib.Variant("(ss)", (BUS + ".Session", "Active")),
            None, Gio.DBusCallFlags.NONE, 3000, None)
        return result.unpack()[0]

    if not session_active():
        raise RuntimeError("The graphical session is not active")

    reply, descriptors = bus.call_with_unix_fd_list_sync(
        BUS, MANAGER, BUS + ".Manager", "Inhibit",
        GLib.Variant("(ssss)", ("handle-lid-switch", "Visage Shell", "Lid settings", "block")),
        None, Gio.DBusCallFlags.NONE, 5000, None, None)
    lock = descriptors.get(reply.unpack()[0])

    def changed(_proxy, properties, _invalidated):
        if not properties.unpack().get("LidClosed") or action == "ignore":
            return
        try:
            if session_active():
                command("systemctl", "--no-ask-password", action, timeout=30)
        except Exception as error:
            print(error, file=sys.stderr, flush=True)

    proxy.connect("g-properties-changed", changed)
    print("active", flush=True)
    try:
        GLib.MainLoop().run()
    finally:
        os.close(lock)


def night_light(kelvin):
    installed = Path(__file__).resolve().parent.parent / "bin/night-light"
    if installed.is_file() and os.access(installed, os.X_OK):
        os.execl(installed, str(installed), kelvin)
    source = Path(__file__).with_name("night-light.c")
    digest = hashlib.sha256(source.read_bytes()).hexdigest()[:16]
    cache = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "visage-shell"
    cache.mkdir(parents=True, exist_ok=True)
    binary = cache / f"night-light-{digest}"
    if not binary.is_file():
        with tempfile.TemporaryDirectory(dir=cache) as staging:
            candidate = Path(staging) / "night-light"
            command("cc", "-O2", str(source), "-o", str(candidate), "-lwayland-client", "-lm",
                    timeout=30)
            candidate.replace(binary)
    os.execl(binary, str(binary), kelvin)


if __name__ == "__main__":
    operations = {"charge": charge, "brightness": brightness, "lid": lid, "night-light": night_light, "keyboard-light": keyboard_light}
    try:
        operation, *args = sys.argv[1:]
        output = operations[operation](*args)
        if output is not None:
            print(json.dumps(output))
    except Exception as error:
        print(error, file=sys.stderr)
        sys.exit(1)
