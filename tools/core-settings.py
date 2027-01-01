"""Settings methods provided by the existing visage-core daemon."""
import json
import os
from pathlib import Path
import re
import runpy
import shutil
import subprocess
import threading

TOOLS = Path(__file__).parent
DESKTOP = runpy.run_path(str(TOOLS / "desktop-settings.py"))
POWER = runpy.run_path(str(TOOLS / "power-display.py"))
SERVICES = runpy.run_path(str(TOOLS / "settings-services.py"))
CLIPBOARD = runpy.run_path(str(TOOLS / "clipboard-store.py"))
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "my-de/appearance.json"
STORE = runpy.run_path(str(TOOLS / "config-store.py"))
SETUP = runpy.run_path(str(TOOLS / "setup-services.py"))
LOCK = threading.RLock()
VERSION = (TOOLS.parent / "VERSION").read_text().strip()

DESKTOP_METHODS = {
    "applications": "applications", "keyboard": "keyboard", "desktop": "desktop",
    "capture-privacy": "capture_privacy", "wallpaper-accent": "wallpaper_accent", "system": "system_info", "check-updates": "check_updates",
    "order-workspaces": "order_workspaces", "theme": "theme", "window-accent": "window_accent",
    "screenshot-directory": "screenshot_directory",
}
POWER_METHODS = {"brightness": "brightness", "keyboard-light": "keyboard_light"}
ANGELOS_SOUNDS = {path.stem: path for path in (TOOLS.parent / "assets/sounds/angelos").glob("*.ogg")}
NOTIFICATION_SOUNDS = {"message", "message-new-instant", "bell", "complete", "dialog-information", "audio-volume-change"}


def configuration():
    with LOCK:
        return STORE["snapshot"]()


CHOICES = {
    "motion.level": {"all", "half", "none"},
    "theme.style": {"visage"},
    "theme.mode": {"light", "dark", "system", "auto"},
    "theme.accentMode": {"default", "manual", "wallpaper"},
    "interface.language": {"ru", "en", "uk"},
    "display.nightMode": {"off", "always", "schedule"},
    "power.lidMode": {"system", "ignore", "suspend", "hibernate"},
    "bar.lyricsZone": {"left", "center", "right"},
    "bar.side": {"top", "bottom"},
    "bar.shape": {"flat", "rounded", "inner", "flare", "islands", "hug", "float"},
    "bar.dockSide": {"top", "bottom"},
    "bar.dockAlignment": {"left", "center", "right"},
    "notifications.position": {"left", "right"},
    "notifications.soundName": NOTIFICATION_SOUNDS | ANGELOS_SOUNDS.keys(),
    "idle.effect": {"random", "decrypt", "rain", "beams", "wave", "typewriter", "hearts", "glitch"},
    "idle.palette": {"accent", "mono", "rainbow"},
}
RANGES = {
    "display.temperature": (2000, 6500), "typography.scale": (0.75, 1.5),
    "visual.radius": (0, 1.5), "visual.opacity": (0.75, 1), "visual.borderWidth": (0, 3), "motion.factor": (0, 2), "bar.height": (24, 72),
    "bar.dockSize": (30, 80), "bar.margin": (0, 24), "bar.width": (55, 100), "bar.radius": (0, 36), "notifications.timeout": (1, 30),
    "clipboard.limit": (1, 100), "clipboard.days": (1, 90),
    "idle.lock": (0, 180), "idle.displayOff": (0, 180), "idle.suspend": (0, 180), "idle.screensaver": (0, 180),
    "wallpaper.winterDriftHeight": (12, 80), "wallpaper.winterIntensity": (10, 120),
}
IDLE_ART_LIMIT = 8192


def validate_setting(key, value):
    if key in {"visual.blur", "bar.cpuCatEnabled", "bar.separators", "bar.workspaceKanji", "wallpaper.winterMode", "wallpaper.winterDrift", "wallpaper.winterWindowSnow", "notifications.sound", "notifications.dndInGames", "audio.equalizerEnabled", "theme.applications.kitty", "theme.applications.prism", "theme.applications.gtk", "theme.applications.qt"} and type(value) is not bool:
        raise ValueError(f"Invalid toggle for {key}")
    if key == "audio.equalizerBands" and (not isinstance(value, list) or len(value) != 10 or any(
            type(gain) not in (int, float) or not -12 <= gain <= 12 for gain in value)):
        raise ValueError("Invalid equalizer bands")
    if key in CHOICES and (not isinstance(value, str) or value not in CHOICES[key]):
        raise ValueError(f"Unsupported value for {key}")
    if key in RANGES:
        low, high = RANGES[key]
        if type(value) not in (int, float) or not low <= value <= high:
            raise ValueError(f"Invalid range for {key}")
    if key == "idle.art" and (not isinstance(value, str) or len(value) > IDLE_ART_LIMIT):
        raise ValueError("Invalid idle art")
    if key in ("display.nightStart", "display.nightEnd") and (
            not isinstance(value, str) or not re.fullmatch(r"(?:[01][0-9]|2[0-3]):[0-5][0-9]", value)):
        raise ValueError("Invalid time")
    if key == "theme.accent" and (not isinstance(value, str) or not re.fullmatch(r"#[0-9a-fA-F]{6}", value)):
        raise ValueError("Invalid accent color")
    if key == "theme.visage.name" and (not isinstance(value, str) or len(value) > 80):
        raise ValueError("Invalid profile name")
    if key in ("theme.visage.overviewVitals", "theme.visage.desktopClock",
               "theme.visage.desktopVitals", "theme.visage.wallpaperPreview") and type(value) is not bool:
        raise ValueError(f"Invalid toggle for {key}")
    if key == "theme.visage.hero" and value != "":
        path = DESKTOP["directory_path"](value)
        if not path.is_file() or not os.access(path, os.R_OK):
            raise ValueError("Не удалось открыть иллюстрацию профиля")
    if key == "wallpaper.directory" and value != "":
        directory = DESKTOP["directory_path"](value)
        if not directory.is_dir() or not os.access(directory, os.R_OK | os.X_OK):
            raise ValueError("Не удалось открыть папку обоев")
    if isinstance(value, dict):
        for child, entry in value.items():
            validate_setting(key + "." + child, entry)


def patch_config(encoded):
    patches = json.loads(encoded)
    if not isinstance(patches, dict):
        raise ValueError("Expected a settings patch object")
    settings = configuration()
    sections = STORE["SECTIONS"]
    touched = set()
    for key, value in patches.items():
        validate_setting(key, value)
        parts = key.split(".")
        if (parts[0] not in sections or len(parts) > 5
                or not all(re.fullmatch(r"[A-Za-z][A-Za-z0-9]*", part) for part in parts)):
            raise ValueError(f"Invalid settings key: {key}")
        if len(parts) == 1 and not isinstance(value, dict):
            raise ValueError("A settings section must be an object")
        touched.add(parts[0])
        current = settings
        for part in parts[:-1]:
            if not isinstance(current.get(part), dict):
                current[part] = {}
            current = current[part]
        current[parts[-1]] = value
    STORE["save"](settings, touched)
    return settings


def capabilities():
    return {"version": VERSION, "niri": bool(os.environ.get("NIRI_SOCKET")),
            "tools": {name: bool(shutil.which(name)) for name in
                      ("niri", "wpctl", "nmcli", "bluetoothctl", "wl-paste", "swaylock", "swayidle",
                       "powerprofilesctl", "systemctl", "xkbcli")},
            "battery": bool(list(Path("/sys/class/power_supply").glob("BAT*"))),
            "chargeLimit": bool(list(Path("/sys/class/power_supply").glob("BAT*/charge_control_end_threshold"))),
            "backlight": bool(list(Path("/sys/class/backlight").glob("*"))),
            "keyboardBacklight": bool(list(Path("/sys/class/leds").glob("*::kbd_backlight")))}


def backup(action="list", identifier=""):
    manual = CONFIG.with_name("appearance.backup.json")
    state = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state")
    root = state / "visage-shell/backups"
    backups = {"manual": manual} if manual.is_file() else {}
    for folder in sorted(root.glob("install.*"), reverse=True):
        if (folder / "appearance.json").is_file():
            backups[folder.name] = folder / "appearance.json"
    if action == "save":
        STORE["write"](manual, configuration())
        backups["manual"] = manual
    elif action == "restore":
        file = backups.get(identifier or "manual")
        if file is None:
            raise ValueError("Backup is unavailable")
        selection = STORE["normalize_theme"](STORE["read"](file))
        for key, value in selection.items():
            if key not in STORE["SECTIONS"] or not isinstance(value, dict):
                raise ValueError("Invalid settings backup")
            validate_setting(key, value)
        STORE["save"](selection, STORE["SECTIONS"])
    elif action != "list":
        raise ValueError("Unknown backup action")
    return {"available": manual.is_file(), "backups": [
        {"id": key, "label": "Ручная копия" if key == "manual" else key} for key in backups
    ]}


def dispatch(method, args):
    if method == "metrics":
        memory = dict(re.findall(r"(?m)^(MemTotal|MemAvailable):\s+(\d+)", Path("/proc/meminfo").read_text()))
        used = round((1 - int(memory["MemAvailable"]) / int(memory["MemTotal"])) * 100)
        return {"load": float(Path("/proc/loadavg").read_text().split()[0]), "memory": used}
    if method == "sound-preview" or method == "notification-sound":
        if args and args[0] in ANGELOS_SOUNDS:
            player = shutil.which("pw-play") or shutil.which("paplay")
            if not player:
                raise RuntimeError("Не удалось воспроизвести звук уведомления")
            DESKTOP["run"](player, str(ANGELOS_SOUNDS[args[0]]))
            return None
        name = args[0] if args else "message"
        validate_setting("notifications.soundName", name)
        source = Path("/usr/share/sounds/freedesktop/stereo") / f"{name}.oga"
        if source.is_file() and (player := shutil.which("pw-play") or shutil.which("paplay")):
            DESKTOP["run"](player, str(source))
        elif shutil.which("canberra-gtk-play"):
            DESKTOP["run"]("canberra-gtk-play", "-i", name)
        else:
            raise RuntimeError("Не удалось воспроизвести звук уведомления")
        return None
    if method == "idle":
        action, = args
        if action == "lock":
            if not shutil.which("swaylock"):
                raise RuntimeError("swaylock is unavailable")
            subprocess.Popen(["swaylock"], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        elif action == "suspend":
            DESKTOP["run"]("systemctl", "--no-ask-password", "suspend")
        elif action in ("display-off", "display-on"):
            DESKTOP["run"]("niri", "msg", "action", "power-" + action[8:] + "-monitors")
        else:
            raise ValueError("Unknown idle action")
        return None
    if method in ("network", "outputs"):
        return SERVICES[method](*args)
    if method == "list-folders":
        return DESKTOP["list_folders"](*args)
    if method == "power-profiles":
        return SERVICES["power_profiles"](*args)
    with LOCK:
        if method == "window-rules":
            rules = SERVICES["window_rules"](*args)
            patch_config(json.dumps({"windows.rules": rules}))
            return rules
        if method in ("autostart", "touchpad", "shortcuts", "extensions"):
            return SERVICES[method](*args)
        if method == "backup":
            return backup(*args)
        if method in ("region", "icons", "setup-bindings"):
            return SETUP[method.replace("-", "_")](*args)
        if method == "clipboard":
            if args and args[0] == "capture":
                raise ValueError("Invalid clipboard action")
            return CLIPBOARD["history"](*args)
        if method == "config.patch":
            return patch_config(*args)
        if method == "config.get":
            return configuration()
        if method == "capabilities":
            return capabilities()
        if method in DESKTOP_METHODS:
            return DESKTOP[DESKTOP_METHODS[method]](*args)
        if method in POWER_METHODS:
            return POWER[POWER_METHODS[method]](*args)
        raise ValueError(f"Unknown visage-core method: {method}")
