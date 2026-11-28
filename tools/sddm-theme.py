"""Prepare downloaded themes for preview and authorize SDDM selection."""

from pathlib import Path
import configparser
import os
import re
import runpy
import shutil
import subprocess
import sys
import tarfile
import tempfile

ROOT = Path(__file__).resolve().parent.parent
INSTALLER = ROOT / "system/sddm/apply-theme.py"
HOST = ROOT / "assets/store/sddm-host"
CONFIG = runpy.run_path(str(INSTALLER))
MEDIA = (
    Path("/usr/lib/qt6/qml/QtMultimedia/qmldir"),
    Path("/usr/lib/qt6/plugins/multimedia/libffmpegmediaplugin.so"),
)
MEDIA_IMPORT = re.compile(r"^\s*import\s+QtMultimedia(?:\s|$)", re.MULTILINE)


def selected_theme():
    try:
        selection = CONFIG["effective_theme"](CONFIG["config_paths"]())
    except (OSError, configparser.Error):
        return ""
    current = selection.get("current", "")
    if not re.fullmatch(r"visage-store-[a-z0-9-]+--[a-f0-9]{16}", current):
        return ""
    directory = Path(selection.get("themedir", "/usr/share/sddm/themes"))
    return current if (directory / current / "metadata.desktop").is_file() else ""


def active_key():
    return selected_theme().removeprefix("visage-store-").rsplit("--", 1)[0]


def authorize(command, stream=None, terminal=False):
    tool = "sudo" if terminal else "pkexec"
    binary = shutil.which(tool)
    if not binary:
        raise RuntimeError("Для применения темы SDDM нужен sudo." if terminal
                           else "Для применения темы SDDM нужен pkexec.")
    option = "--" if terminal else "--disable-internal-agent"
    result = subprocess.run([binary, option, *command], stdin=stream, capture_output=True, text=True)
    if result.returncode in (126, 127) and not terminal:
        raise RuntimeError("Действие SDDM отменено или не получило разрешение.")
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or result.stdout.strip() or "Не удалось настроить SDDM.")
    return result.stdout.strip()


def terminal_command(key):
    command = ["/usr/bin/python3", str(ROOT / "tools/visage-store.py"), "visage-store", "apply-terminal", key]
    if kitty := shutil.which("kitty"):
        return [kitty, "--hold", "--title", "Visage Store · SDDM", *command]
    if alacritty := shutil.which("alacritty"):
        return [alacritty, "--hold", "--title", "Visage Store · SDDM", "-e", *command]
    if xterm := shutil.which("xterm"):
        return [xterm, "-hold", "-T", "Visage Store · SDDM", "-e", *command]
    raise RuntimeError("Нужен терминал Kitty, Alacritty или XTerm.")


def requires_media(target):
    return any(MEDIA_IMPORT.search(file.read_text(encoding="utf-8", errors="replace"))
               for file in target.rglob("*.qml") if file.is_file() and not file.is_symlink())


def ensure_media(target, terminal=False):
    if not requires_media(target) or all(path.is_file() for path in MEDIA):
        return
    if not Path("/usr/bin/pacman").is_file():
        raise RuntimeError("Для видео в SDDM нужен Qt Multimedia с FFmpeg.")
    authorize(["/usr/bin/pacman", "-S", "--needed", "--noconfirm", "qt6-multimedia", "qt6-multimedia-ffmpeg"],
              terminal=terminal)
    if not all(path.is_file() for path in MEDIA):
        raise RuntimeError("Для видео в SDDM нужен Qt Multimedia с FFmpeg.")


def update_host(target):
    if not (target / "theme/Main.qml").is_file():
        return
    for asset in ("Main.qml", "metadata.desktop"):
        payload = (HOST / asset).read_text()
        loaded = target / asset
        if not loaded.is_file() or loaded.is_symlink() or loaded.read_text() != payload:
            CONFIG["write_atomic"](loaded, payload)


def preview(target):
    greeter = shutil.which("sddm-greeter-qt6") or shutil.which("sddm-greeter")
    if not greeter:
        raise RuntimeError("Для предпросмотра нужен SDDM.")
    update_host(target)
    ensure_media(target)
    return {"command": [greeter, "--test-mode", "--theme", str(target)]}


def apply(key, target, terminal=False):
    if not shutil.which("sddm"):
        raise RuntimeError("Для применения темы нужен SDDM.")
    update_host(target)
    ensure_media(target, terminal)
    with tempfile.TemporaryFile() as package:
        with tarfile.open(fileobj=package, mode="w") as archive:
            for file in sorted(target.rglob("*")):
                if file.is_symlink() or not (file.is_file() or file.is_dir()):
                    raise ValueError("Недопустимый файл темы SDDM.")
                if file.is_file():
                    archive.add(file, arcname=str(file.relative_to(target)), recursive=False)
        package.seek(0)
        installed = authorize(["/usr/bin/python3", "-I", "-c", INSTALLER.read_text(), key], package, terminal)
    if not installed or installed != selected_theme() or active_key() != key:
        raise RuntimeError("SDDM не сохранил выбор темы.")
    return {"activeSddm": key}


def install_default():
    data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    key = "ryo-sddm-pixel-sakura"
    target = data / "visage-store/sddm" / key
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as temporary:
        stage = Path(temporary) / "pixel-sakura"
        shutil.copytree(ROOT / "assets/store/pixel-sakura", stage)
        result = apply(key, stage, terminal=True)
        if not target.exists():
            stage.replace(target)
    return result


if __name__ == "__main__":
    try:
        if sys.argv[1:] != ["install-default"]:
            raise ValueError("Usage: sddm-theme.py install-default")
        install_default()
    except (OSError, RuntimeError, ValueError) as error:
        print(error, file=sys.stderr)
        sys.exit(1)
