"""Session integrations used by Visage Shell settings."""

import fcntl
import json
import os
from pathlib import Path
import platform
import re
import runpy
import shutil
import subprocess
import sys
import tempfile
from xml.etree import ElementTree

CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
NIRI = Path(os.environ.get("NIRI_CONFIG") or CONFIG / "niri/config.kdl").resolve()
KEYBOARD = NIRI.with_name("visage-keyboard.kdl")
KEYBOARD_INCLUDE = 'include "visage-keyboard.kdl"'
LAYOUTS_HEADER = "// Visage layouts: "
SHORTCUT_HEADER = "// Visage shortcut: "
DEFAULT_SHORTCUT = "Alt+Shift"
SCREENSHOT_HEADER = "// Visage screenshot directory: "
SCREENSHOT_DEFAULT = Path.home() / "Pictures/Screenshots"
LAYOUT_SHORTCUTS = {
    DEFAULT_SHORTCUT: None,
    "Alt+Space": "Alt+Space",
    "Ctrl+Space": "Ctrl+Space",
    "Win+Alt+Space": "Mod+Alt+Space",
    "Win+Shift+Space": "Mod+Shift+Space",
}
MIME_TYPES = {
    "fileManager": ("inode/directory",),
    "editor": ("text/plain",),
    "player": ("video/mp4", "audio/mpeg"),
    "images": ("image/png", "image/jpeg"),
    "browser": ("x-scheme-handler/http", "x-scheme-handler/https", "text/html"),
}


def run(*args):
    result = subprocess.run(args, capture_output=True, text=True, timeout=8)
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or f"{args[0]}: код {result.returncode}")
    return result.stdout.strip()


def atomic_write(path, content):
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as file:
        temporary = Path(file.name)
        try:
            with file:
                file.write(content)
            temporary.replace(path)
        finally:
            temporary.unlink(missing_ok=True)


def applications(slot, desktop_id=None):
    from gi.repository import Gio, GioUnix

    if slot.startswith("mime:"):
        mime = slot[5:].strip()
        if not re.fullmatch(r"[A-Za-z0-9.+_-]+/[A-Za-z0-9.+_-]+", mime):
            raise ValueError("Invalid MIME type")
        types = (mime,)
    else:
        if slot not in MIME_TYPES and slot != "terminal":
            raise ValueError("Unknown application role")
        types = MIME_TYPES.get(slot, ())
    candidates = []
    for app in Gio.AppInfo.get_all():
        if not app.should_show():
            continue
        if types:
            if not set(types).issubset(app.get_supported_types() or []):
                continue
        elif "TerminalEmulator" not in (app.get_categories() or "").split(";"):
            continue
        candidates.append(dict(id=app.get_id(), name=app.get_display_name()))

    if desktop_id is not None and types:
        if not any(app["id"] == desktop_id for app in candidates):
            raise ValueError("Приложение не поддерживает этот тип файлов или ссылок")
        app = GioUnix.DesktopAppInfo.new(desktop_id)
        previous = [Gio.AppInfo.get_default_for_type(mime, False) for mime in types]
        changed = []
        try:
            for mime in types:
                if not app.set_as_default_for_type(mime):
                    raise RuntimeError(f"Не удалось назначить приложение для {mime}")
                changed.append(mime)
        except Exception:
            for mime, old in zip(changed, previous):
                if old is not None:
                    old.set_as_default_for_type(mime)
            raise

    defaults = [Gio.AppInfo.get_default_for_type(mime, False) for mime in types]
    return dict(apps=sorted(candidates, key=lambda app: app["name"].casefold()),
                defaults=[app.get_id() if app else "" for app in defaults])


def browser():
    from gi.repository import Gio

    app = Gio.AppInfo.get_default_for_type("x-scheme-handler/https", True)
    if app is None:
        raise RuntimeError("Браузер по умолчанию не найден")
    app.launch([], None)


def terminal(desktop_id):
    from gi.repository import GioUnix

    if not desktop_id.endswith(".desktop"):
        desktop_id += ".desktop"
    app = GioUnix.DesktopAppInfo.new(desktop_id)
    if app is None:
        os.execlp("alacritty", "alacritty")
    app.launch([], None)


def keyboard_catalog():
    root = ElementTree.parse("/usr/share/X11/xkb/rules/evdev.xml")
    catalog = []
    for layout in root.findall("./layoutList/layout"):
        code = layout.findtext("configItem/name")
        name = layout.findtext("configItem/description")
        catalog.append(dict(id=code, name=name))
        for variant in layout.findall("./variantList/variant"):
            variant_code = variant.findtext("configItem/name")
            catalog.append(dict(id=f"{code}:{variant_code}",
                                name=variant.findtext("configItem/description")))
    return catalog


def keyboard_config(layouts, shortcut):
    content = (LAYOUTS_HEADER + json.dumps(layouts) + "\n"
               + SHORTCUT_HEADER + shortcut + "\n")
    if layouts:
        pairs = [item.partition(":") for item in layouts]
        layout = ",".join(pair[0] for pair in pairs)
        variant = ",".join(pair[2] for pair in pairs)
        options = "grp:alt_shift_toggle" if shortcut == DEFAULT_SHORTCUT else ""
        run("xkbcli", "compile-keymap", "--test", "--layout", layout,
            "--variant", variant, "--options", options)
        content += (
            "input {\n    keyboard {\n        xkb {\n"
            f"            layout {json.dumps(layout)}\n"
            f"            variant {json.dumps(variant)}\n"
        )
        if options:
            content += f"            options {json.dumps(options)}\n"
        content += "        }\n    }\n}\n"
    binding = LAYOUT_SHORTCUTS[shortcut]
    if binding is None:
        return content
    return content + (
        "binds {\n"
        f'    {binding} hotkey-overlay-title="Следующая раскладка" {{ switch-layout "next"; }}\n'
        "}\n"
    )


def write_niri_include(path, config, content):
    # Stage alongside the main file so its other relative includes still resolve.
    with tempfile.NamedTemporaryFile(dir=NIRI.parent) as staged_include, \
            tempfile.NamedTemporaryFile(dir=NIRI.parent) as staged_config:
        staged_include.write(content.encode())
        staged_include.flush()
        marker = f'include "{path.name}"'
        candidate = config.replace(marker, f'include "{Path(staged_include.name).name}"')
        staged_config.write(candidate.encode())
        staged_config.flush()
        run("niri", "validate", "-c", staged_config.name)
    atomic_write(path, content)


def directory_path(value):
    if not isinstance(value, str) or not value.isprintable() or len(value) > 4096:
        raise ValueError("Укажите абсолютный путь к папке")
    path = Path(value).expanduser()
    if not path.is_absolute():
        raise ValueError("Укажите абсолютный путь к папке")
    return path.resolve()


def screenshot_directory(value=None):
    target = NIRI.with_name("visage-screenshots.kdl")
    if value is None:
        try:
            with target.open() as stream:
                header = stream.readline()
        except FileNotFoundError:
            header = ""
        saved = (json.loads(header[len(SCREENSHOT_HEADER):])
                 if header.startswith(SCREENSHOT_HEADER) else str(SCREENSHOT_DEFAULT))
        return {"directory": saved}

    directory = directory_path(value) if value != "" else SCREENSHOT_DEFAULT
    config = NIRI.read_text()
    if f'include "{target.name}"' not in config:
        raise RuntimeError("В конфигурации Niri отсутствует подключение visage-screenshots.kdl")
    directory.mkdir(parents=True, exist_ok=True)
    if not os.access(directory, os.W_OK | os.X_OK):
        raise PermissionError("Нет доступа на запись в папку снимков")
    template = str(directory).replace("%", "%%").rstrip("/") + "/%Y-%m/Screenshot from %Y-%m-%d %H-%M-%S.png"
    content = SCREENSHOT_HEADER + json.dumps(str(directory), ensure_ascii=False) + "\n"
    content += "screenshot-path " + json.dumps(template, ensure_ascii=False) + "\n"
    write_niri_include(target, config, content)
    return {"directory": str(directory)}


def list_folders(value):
    path = directory_path(value)
    entries = sorted((child for child in path.iterdir() if child.is_dir()),
                     key=lambda child: (child.name.startswith("."), child.name.casefold()))
    return {
        "path": str(path),
        "parent": str(path.parent) if path.parent != path else "",
        "entries": [{"name": child.name, "path": str(child)} for child in entries],
    }


def desktop(section=None, *values):
    path = NIRI.with_name("visage-desktop.kdl")
    config = NIRI.read_text()
    if f'include "{path.name}"' not in config:
        raise RuntimeError("В конфигурации Niri отсутствует подключение visage-desktop.kdl")
    marker = "// Visage desktop: "
    defaults = {"mouse": ["adaptive", 0, 0], "layout": [16, 0, 0, 30, 0, 4, 6], "layoutExtra": ["never", 50, 100]}
    with path.with_suffix(".lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        first = path.read_text().splitlines() if path.exists() else []
        state = json.loads(first[0][len(marker):]) if first and first[0].startswith(marker) else defaults
        state.setdefault("layoutExtra", defaults["layoutExtra"])
        state.setdefault("niri2612", [0, 0])
        if section == "mouse":
            profile, speed, scroll = values
            speed, scroll = int(speed), int(scroll)
            if profile not in ("adaptive", "flat") or not -100 <= speed <= 100 or scroll not in (0, 1):
                raise ValueError("Invalid mouse settings")
            state["mouse"] = [profile, speed, scroll]
        elif section == "layout":
            settings = list(map(int, values[:7]))
            if len(values) in (10, 12):
                center, width, speed = values[7], int(values[8]), int(values[9])
                if center not in ("never", "always", "on-overflow") or not 10 <= width <= 100 or not 0 <= speed <= 200:
                    raise ValueError("Invalid column or animation settings")
                state["layoutExtra"] = [center, width, speed]
                if len(values) == 12:
                    t_bg, fs_vrr = int(values[10]), int(values[11])
                    if t_bg not in (0, 1) or fs_vrr not in (0, 1):
                        raise ValueError("Invalid Niri v26.12 layout settings")
                    state["niri2612"] = [t_bg, fs_vrr]
            elif len(values) != 7:
                raise ValueError("Invalid window settings")
            bounds = [(0, 48), (0, 8), (0, 1), (0, 80), (0, 32), (0, 8), (1, 12)]
            if len(settings) != len(bounds) or any(not low <= value <= high for value, (low, high) in zip(settings, bounds)):
                raise ValueError("Invalid window settings")
            state["layout"] = settings
        elif section not in (None, "initialize"):
            raise ValueError("Invalid desktop settings section")

        if section:
            profile, speed, scroll = state["mouse"]
            gap, border, shadow, blur, radius, focus, count = state["layout"]
            t_bg, fs_vrr = state["niri2612"]
            content = marker + json.dumps(state) + "\n"
            content += ('input {\n    mouse {\n'
                        f'        accel-profile "{profile}"\n        accel-speed {speed / 100:.2f}\n'
                        + ('        natural-scroll\n' if scroll else '')
                        + '    }\n}\n')
            center, width, animation = state["layoutExtra"]
            content += ('layout {\n'
                        f'    gaps {gap}\n'
                        f'    center-focused-column "{center}"\n'
                        f'    default-column-width {{ proportion {width / 100:.2f}; }}\n'
                        + ('    fullscreen-backdrop-color "transparent"\n' if t_bg else '')
                        + f'    border {{ {"on" if border else "off"}; width {max(1, border)}; }}\n'
                        + f'    shadow {{ {"on" if shadow else "off"}; softness {blur}; }}\n'
                        + f'    focus-ring {{ {"on" if focus else "off"}; width {max(1, focus)}; }}\n'
                        '}\n')
            motion = "off" if animation == 0 else f"slowdown {animation / 100:.2f}"
            content += f"animations {{ {motion}; }}\n"
            if radius:
                content += f'window-rule {{ geometry-corner-radius {radius}; clip-to-geometry true; }}\n'
            if fs_vrr:
                content += 'window-rule { variable-refresh-rate "fullscreen-only"; }\n'
            content += "".join(f'workspace "visage-{number}" {{}}\n' for number in range(1, count + 1))
            write_niri_include(path, config, content)
        return state


def workspace_moves(workspaces):
    by_output = {}
    for workspace in sorted(workspaces, key=lambda item: item["idx"]):
        match = re.fullmatch(r"visage-(\d+)", workspace.get("name") or "")
        if match and workspace.get("output"):
            by_output.setdefault(workspace["output"], []).append((int(match[1]), workspace["name"]))
    for names in by_output.values():
        ordered = sorted(names)
        if names != ordered:
            for index, (_, name) in enumerate(ordered, 1):
                yield name, index


def order_workspaces():
    workspaces = json.loads(run("niri", "msg", "--json", "workspaces"))
    moves = list(workspace_moves(workspaces))
    for name, index in moves:
        run("niri", "msg", "action", "move-workspace-to-index", "--reference", name, str(index))
    if moves:
        workspaces = json.loads(run("niri", "msg", "--json", "workspaces"))
        if list(workspace_moves(workspaces)):
            raise RuntimeError("Niri did not apply the workspace order")
    order = [
        workspace["name"][7:] for workspace in sorted(workspaces, key=lambda item: (item.get("output") or "", item["idx"]))
        if re.fullmatch(r"visage-\d+", workspace.get("name") or "")
    ]
    return {"order": order}


CAPTURE_PRIVACY_RULES = (
    'window-rule { block-out-from "screen-capture"; }\n'
    'layer-rule { exclude layer="background"; block-out-from "screen-capture"; }\n'
)


def capture_privacy(action="status"):
    target = NIRI.with_name("visage-privacy.kdl")
    previous = target.read_text() if target.exists() else ""
    enabled = CAPTURE_PRIVACY_RULES in previous
    if action == "status":
        return {"enabled": enabled}
    if action != "toggle":
        raise ValueError("Unknown capture privacy action")
    config = NIRI.read_text()
    if f'include "{target.name}"' not in config:
        raise RuntimeError("The Niri configuration does not include visage-privacy.kdl")
    enabled = not enabled
    content = "// Generated by Visage Core.\n" + (CAPTURE_PRIVACY_RULES if enabled else "")
    write_niri_include(target, config, content)
    try:
        run("niri", "msg", "action", "load-config-file")
    except (OSError, RuntimeError, subprocess.TimeoutExpired):
        atomic_write(target, previous)
        raise
    return {"enabled": enabled}


def window_accent(mode, accent):
    if mode not in ("dark", "light") or not re.fullmatch("#[0-9a-fA-F]{6}", accent):
        raise ValueError("Invalid window accent")
    config = NIRI.read_text()
    path = NIRI.with_name("visage-accent.kdl")
    if f'include "{path.name}"' not in config:
        return None
    base = (52, 55, 66) if mode == "dark" else (188, 194, 205)
    rgb = tuple(int(accent[index:index + 2], 16) for index in (1, 3, 5))
    inactive = "#" + "".join(f"{round(original * 0.72 + shade * 0.28):02x}"
                              for original, shade in zip(base, rgb))
    shadow = "#" + "".join(f"{round(channel * 0.20):02x}" for channel in rgb) + "70"
    content = (
        "// Generated by Visage Shell.\n"
        "layout {\n"
        f'    focus-ring {{ active-color "{accent}"; inactive-color "{inactive}"; }}\n'
        f'    border {{ active-color "{accent}"; inactive-color "{inactive}"; }}\n'
        f'    shadow {{ color "{shadow}"; }}\n'
        "}\n"
    )
    if not path.exists() or path.read_text() != content:
        write_niri_include(path, config, content)


def keyboard(*args):
    catalog = keyboard_catalog()
    config = NIRI.read_text()
    if not KEYBOARD.is_file() or KEYBOARD_INCLUDE not in config:
        raise RuntimeError("В конфигурации Niri отсутствует подключение visage-keyboard.kdl")

    selected = []
    shortcut = DEFAULT_SHORTCUT
    for line in KEYBOARD.read_text().splitlines():
        if line.startswith(LAYOUTS_HEADER):
            selected = json.loads(line[len(LAYOUTS_HEADER):])
        elif line.startswith(SHORTCUT_HEADER):
            shortcut = line[len(SHORTCUT_HEADER):]

    if args:
        if args == ("--system",):
            selected = []
        elif len(args) == 2 and args[0] == "--shortcut":
            shortcut = args[1]
        else:
            allowed = {item["id"] for item in catalog}
            if not 2 <= len(args) <= 4 or len(set(args)) != len(args) or not set(args) <= allowed:
                raise ValueError("Выберите от двух до четырёх разных раскладок")
            selected = list(args)
        if shortcut not in LAYOUT_SHORTCUTS:
            raise ValueError("Это сочетание клавиш недоступно")
        content = keyboard_config(selected, shortcut)

        write_niri_include(KEYBOARD, config, content)

    return dict(catalog=catalog, selected=selected, shortcut=shortcut, shortcuts=list(LAYOUT_SHORTCUTS))


def wallpaper_accent(path):
    from colorsys import rgb_to_hls, hls_to_rgb
    try:
        from PIL import Image

        with Image.open(path) as image:
            image.draft("RGB", (96, 96))
            image.thumbnail((96, 96))
            colors = image.convert("RGB").quantize(16).convert("RGB").getcolors(16)
    except ImportError:
        if not shutil.which("magick"):
            raise RuntimeError("Pillow or ImageMagick is required to read wallpaper colours")
        pixels = subprocess.check_output(
            ["magick", f"{path}[0]", "-thumbnail", "96x96>", "-colorspace", "sRGB",
             "-depth", "8", "RGB:-"], stderr=subprocess.DEVNULL, timeout=10)
        counts = {}
        for index in range(0, len(pixels) - 2, 3):
            rgb = tuple(pixels[index:index + 3])
            counts[rgb] = counts.get(rgb, 0) + 1
        colors = [(count, rgb) for rgb, count in counts.items()]
    candidates = []
    for count, rgb in colors or []:
        hue, lightness, saturation = rgb_to_hls(*(component / 255 for component in rgb))
        if count < 3 or saturation < 0.09 or not 0.10 < lightness < 0.90:
            continue
        score = count ** 0.55 * saturation * (1 - abs(0.5 - lightness))
        candidates.append((score, hue, lightness, saturation))
    if not candidates:
        return None
    _, hue, lightness, saturation = max(candidates)
    rgb = hls_to_rgb(hue, min(0.66, max(0.45, lightness)), min(0.82, saturation))
    return "#" + "".join(f"{round(component * 255):02x}" for component in rgb)


def theme(mode):
    if mode not in ("dark", "light"):
        raise ValueError("Unsupported color scheme")
    schema = "org.gnome.desktop.interface"
    desired = {"color-scheme": f"'prefer-{mode}'",
               "gtk-theme": "'Adwaita-dark'" if mode == "dark" else "'Adwaita'"}
    for key, value in desired.items():
        if run("gsettings", "get", schema, key) != value:
            run("gsettings", "set", schema, key, value)
            if run("gsettings", "get", schema, key) != value:
                raise RuntimeError(f"Не удалось применить системное значение {key}")


BIBATA = "Bibata-Modern-Ice"
CURSOR_THEME_NAME = re.compile(r"[\w. -]+")
CURSOR_HEADER = "# Generated by Visage Core.\n"
CURSOR_FIELDS = {
    "theme": ("cursor-theme", "// Previous GTK cursor: "),
    "size": ("cursor-size", "// Previous GTK cursor size: "),
}
CURSOR_SCHEMA = "org.gnome.desktop.interface"
CURSOR_SIZE_RANGE = (8, 128)


def cursor_themes():
    data_home = os.environ.get("XDG_DATA_HOME") or str(Path.home() / ".local/share")
    data_dirs = (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")
    icon_dirs = [Path.home() / ".icons", *(Path(folder) / "icons" for folder in [data_home, *data_dirs] if folder)]
    icon_dirs.extend(Path(path).expanduser() for path in os.environ.get("XCURSOR_PATH", "").split(":") if path)
    themes = set()
    for folder in icon_dirs:
        if folder.is_dir():
            themes.update(item.name for item in folder.iterdir() if item.name != "default"
                          and CURSOR_THEME_NAME.fullmatch(item.name)
                          and (item / "cursors/left_ptr").is_file())
    return sorted(themes, key=str.casefold)


def cursor_install_command():
    helper = shutil.which("paru") or shutil.which("yay")
    if not helper:
        raise RuntimeError("Для установки Bibata из AUR нужен paru или yay")
    command = [helper, "--aur", "-S", "--needed", "bibata-cursor-theme-bin"]
    if terminal := shutil.which("kitty"):
        return [terminal, "--title", "Bibata Modern Ice", *command]
    if terminal := shutil.which("alacritty") or shutil.which("xterm"):
        return [terminal, "-e", *command]
    raise RuntimeError("Для установки Bibata нужен терминал Kitty, Alacritty или XTerm")


def configured_cursor(ignored):
    parser = runpy.run_path(str(Path(__file__).with_name("niri-shortcuts.py")))
    size, theme = 24, ""
    for header, children in parser["config_nodes"](NIRI, {ignored.resolve()}):
        if header[0] != "cursor":
            continue
        for field, _ in children:
            if len(field) != 2:
                continue
            if field[0] == "xcursor-size":
                token = field[1].replace("_", "")
                size = int(token, 10 if token.lstrip("+-").isdigit() else 0)
            elif field[0] == "xcursor-theme":
                theme = parser["string"](field[1])
    return size, theme


def sync_cursor_file(path, content):
    if path.is_symlink():
        return
    previous = read(path)
    if previous and not previous.startswith(CURSOR_HEADER):
        return
    if content:
        updated = CURSOR_HEADER + content
        if updated != previous:
            path.parent.mkdir(parents=True, exist_ok=True)
            atomic_write(path, updated)
    elif previous:
        path.unlink()


def sync_steam_cursor(data, selection, theme, size):
    steam = data / "applications/steam.desktop"
    content = ""
    if shutil.which("steam") and (selection["theme"] or selection["size"] is not None):
        search = (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")
        source = next((Path(folder) / "applications/steam.desktop" for folder in search
                       if folder and (Path(folder) / "applications/steam.desktop").is_file()), None)
        if source:
            # Desktop Entry Exec uses its own argument quoting, even without a shell.
            assignment = f'"XCURSOR_THEME={theme}"' if " " in theme else f"XCURSOR_THEME={theme}"
            content = re.sub(r"(?m)^Exec=", f"Exec=env {assignment} XCURSOR_SIZE={size} ", source.read_text())
    sync_cursor_file(steam, content)


def sync_cursor_apps(selection, default_size):
    data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    cursor = selection["theme"]
    content = f"[Icon Theme]\nInherits={cursor}\n" if cursor else ""
    for icon_dir in {data / "icons", Path.home() / ".icons"}:
        sync_cursor_file(icon_dir / "default/index.theme", content)

    size = selection["size"] or default_size
    if cursor:
        optional_command("gsettings", "set", CURSOR_SCHEMA, "cursor-theme", cursor)
    if selection["size"] is not None:
        optional_command("gsettings", "set", CURSOR_SCHEMA, "cursor-size", str(size))
    app_theme = cursor or optional_command("gsettings", "get", CURSOR_SCHEMA, "cursor-theme").strip("'") or "default"
    if not CURSOR_THEME_NAME.fullmatch(app_theme):
        app_theme = "default"
    sync_steam_cursor(data, selection, app_theme, size)
    environment = [f"XCURSOR_THEME={app_theme}", f"XCURSOR_SIZE={size}"]
    optional_command("dbus-update-activation-environment", "--systemd", *environment)
    if os.environ.get("DISPLAY") and shutil.which("xrdb"):
        subprocess.run(["xrdb", "-merge"], input=f"Xcursor.theme: {app_theme}\nXcursor.size: {size}\n",
                       text=True, capture_output=True, timeout=5, check=False)


def cursor_theme(action="status", value=None):
    target = NIRI.with_name("visage-cursor.kdl")
    config = NIRI.read_text()
    marker = f'include "{target.name}"'
    included = marker in config
    previous = read(target) if included else ""
    size_match = re.search(r"\bxcursor-size (\d+)", previous)
    theme_match = re.search(r'^\s*xcursor-theme ("(?:\\.|[^"\\])*")', previous, re.MULTILINE)
    old = {
        "theme": json.loads(theme_match[1]) if theme_match else None,
        "size": int(size_match[1]) if size_match else None,
    }
    default_size, default_theme = configured_cursor(target)
    available = cursor_themes()
    installed = BIBATA in available

    def state(selection):
        size = selection["size"] or default_size
        gtk_theme = optional_command("gsettings", "get", CURSOR_SCHEMA, "cursor-theme")
        if selection["theme"]:
            gtk_theme = next((json.loads(line[len(CURSOR_FIELDS["theme"][1]):])
                              for line in read(target).splitlines()
                              if line.startswith(CURSOR_FIELDS["theme"][1])), "")
        system_theme = default_theme or gtk_theme.strip("'\"") or "Adwaita"
        names = ["system", *available]
        if not installed:
            names.append(BIBATA)
        render = runpy.run_path(str(Path(__file__).with_name("cursor_preview.py")))["previews"]
        images = render([system_theme, *available], min(60, max(24, size)))
        return {
            "theme": selection["theme"] or "system", "installed": installed,
            "size": size, "customSize": selection["size"] is not None,
            "themes": [{"id": name, "preview": images.get(system_theme if name == "system" else name, [])}
                       for name in names],
        }

    choices = old.copy()
    if action == "status":
        return state(old)
    if action == "sync":
        sync_cursor_apps(old, default_size)
        return {}
    if action in ("system", "bibata", "apply-installed", "select"):
        selected = {"system": None, "bibata": BIBATA, "apply-installed": BIBATA}.get(action, value)
        if selected == BIBATA and not installed:
            if action == "apply-installed":
                raise RuntimeError("Установка Bibata не завершена")
            return {**state(old), "installCommand": cursor_install_command()}
        if action == "select" and selected not in available:
            raise ValueError("Тема курсора недоступна")
        choices["theme"] = selected
    elif action == "size":
        size = None if value == "default" else int(value)
        if size is not None and not CURSOR_SIZE_RANGE[0] <= size <= CURSOR_SIZE_RANGE[1]:
            raise ValueError("Размер курсора должен быть от 8 до 128")
        choices["size"] = size
    else:
        raise ValueError("Unknown cursor action")
    if choices == old:
        sync_cursor_apps(choices, default_size)
        return state(old)

    content = "// Generated by Visage Core.\n"
    previous_gtk = {}
    fields = []
    for field, (key, prefix) in CURSOR_FIELDS.items():
        path = "/org/gnome/desktop/interface/" + key
        header = next((line for line in previous.splitlines() if line.startswith(prefix)), None)
        saved = json.loads(header[len(prefix):]) if header else ""
        if choices[field] is not None:
            if old[field] is None:
                saved = optional_command("dconf", "read", path)
            content += prefix + json.dumps(saved) + "\n"
            fields.append(f'    xcursor-{field} {json.dumps(choices[field])}\n')
        previous_gtk[field] = saved
    if fields:
        content += "cursor {\n" + "".join(fields) + "}\n"

    updated = config if included else config.rstrip() + "\n\n" + marker + "\n"
    old_content = target.read_text() if target.exists() else None
    write_niri_include(target, updated, content)
    try:
        if not included:
            atomic_write(NIRI, updated)
        run("niri", "msg", "action", "load-config-file")
    except (OSError, RuntimeError, subprocess.TimeoutExpired):
        if not included:
            atomic_write(NIRI, config)
        if old_content is None:
            target.unlink(missing_ok=True)
        else:
            atomic_write(target, old_content)
        raise

    for field, (key, _) in CURSOR_FIELDS.items():
        if choices[field] == old[field]:
            continue
        if choices[field] is not None:
            optional_command("gsettings", "set", CURSOR_SCHEMA, key, str(choices[field]))
        else:
            path = "/org/gnome/desktop/interface/" + key
            if optional_command("dconf", "read", path) == repr(old[field]):
                if previous_gtk[field]:
                    optional_command("dconf", "write", path, previous_gtk[field])
                else:
                    optional_command("dconf", "reset", path)
    sync_cursor_apps(choices, default_size)
    return state(choices)


def optional_command(*args):
    try:
        return run(*args)
    except (OSError, RuntimeError, subprocess.TimeoutExpired):
        return ""


def read(path):
    try:
        return Path(path).read_text().strip()
    except OSError:
        return ""


def version_key(label):
    version = re.fullmatch(r"v?(\d+)\.(\d+)(?:\.(\d+))?(?:-?(alpha|beta|rc)(?:[.-]?(\d+))?)?",
                           label, re.IGNORECASE)
    if not version:
        return None
    major, minor, patch, stage, revision = version.groups()
    precedence = {"alpha": 0, "beta": 1, "rc": 2, "": 3}
    return (int(major), int(minor), int(patch or 0), precedence[(stage or "").lower()],
            int(revision or 0))


UPDATE_REPOSITORY = "Dseelis/visage-shell"


def check_updates(current, legacy_current=None):
    from urllib.request import Request, urlopen

    # Older shells sent the configured repository before the installed version.
    if legacy_current is not None:
        current = legacy_current
    repository = UPDATE_REPOSITORY
    from urllib.error import HTTPError
    headers = {"Accept": "application/vnd.github+json", "User-Agent": "Visage-Shell"}
    token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
    if not token:
        try:
            credentials = subprocess.run(["git", "credential", "fill"],
                input=f"protocol=https\nhost=github.com\npath={repository}.git\n\n",
                text=True, capture_output=True, timeout=4, check=False,
                env={**os.environ, "GIT_TERMINAL_PROMPT": "0", "GIT_ASKPASS": "/usr/bin/false"})
            if credentials.returncode == 0:
                token = next((line[9:] for line in credentials.stdout.splitlines() if line.startswith("password=")), None)
        except (OSError, subprocess.TimeoutExpired):
            pass
    if token:
        headers["Authorization"] = "Bearer " + token
    request = Request(f"https://api.github.com/repos/{repository}/releases?per_page=30", headers=headers)
    try:
        with urlopen(request, timeout=10) as reply:
            releases = json.load(reply)
    except HTTPError as error:
        if error.code in (401, 404):
            raise RuntimeError("Проверьте доступ к репозиторию Visage Shell в GitHub.") from None
        raise
    versions = [(key, release["tag_name"], release) for release in releases
                if not release.get("draft") and (key := version_key(release.get("tag_name", "")))]
    if not versions:
        return {"status": "empty"}
    key, tag, release = max(versions, key=lambda item: item[:2])
    return {"status": "available" if key > version_key(current) else "current",
            "version": tag, "url": f"https://github.com/{repository}/releases/tag/{tag}",
            "notes": str(release.get("body") or "")[:4000]}


def system_info():
    cpu = re.search(r"^model name\s*:\s*(.+)$", read("/proc/cpuinfo"), re.M)
    memory = re.search(r"^MemTotal:\s+(\d+)", read("/proc/meminfo"), re.M)
    os_release = platform.freedesktop_os_release()
    pci = optional_command("lspci", "-mm")
    gpus = []
    for line in pci.splitlines():
        fields = re.findall(r'"([^"]*)"', line)
        if len(fields) >= 3 and fields[0] in ("VGA compatible controller", "3D controller", "Display controller"):
            gpus.append(f"{fields[1]} · {fields[2]}")
    return {
        "os": os_release.get("PRETTY_NAME", ""),
        "hostname": platform.node(),
        "device": " ".join(filter(None, [read("/sys/class/dmi/id/sys_vendor"),
                                         read("/sys/class/dmi/id/product_name")])),
        "kernel": platform.release(),
        "architecture": platform.machine(),
        "cpu": cpu[1] if cpu else "",
        "threads": os.cpu_count(),
        "memory": round(int(memory[1]) / 1024**2, 1) if memory else None,
        "gpus": gpus,
        "niri": optional_command("niri", "--version"),
        "quickshell": optional_command("qs", "--version"),
    }


if __name__ == "__main__":
    operations = {"applications": applications, "keyboard": keyboard,
                  "theme": theme, "system": system_info, "browser": browser, "terminal": terminal,
                  "wallpaper-accent": wallpaper_accent, "desktop": desktop, "check-updates": check_updates,
                  "screenshot-directory": screenshot_directory, "cursor-theme": cursor_theme,
                  "list-folders": list_folders,
                  "order-workspaces": order_workspaces, "window-accent": window_accent}
    try:
        operation, *args = sys.argv[1:]
        print(json.dumps(operations[operation](*args), ensure_ascii=False))
    except Exception as error:
        print(str(error), file=sys.stderr)
        sys.exit(1)
