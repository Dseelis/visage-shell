"""Install a theme archive and select it for the next SDDM greeter."""

import configparser
import fcntl
from hashlib import sha256
import os
from pathlib import Path, PurePosixPath
import re
import stat
import sys
import tarfile
import tempfile


def config_paths(etc=Path("/etc"), vendor=Path("/usr/lib/sddm/sddm.conf.d")):
    return [*sorted(vendor.glob("*.conf")), *sorted((etc / "sddm.conf.d").glob("*.conf")), etc / "sddm.conf"]


def theme_options(file):
    config = configparser.ConfigParser(interpolation=None, strict=False, delimiters=("=",))
    config.read(file, encoding="utf-8")
    return config["Theme"] if config.has_section("Theme") else {}


def effective_theme(paths):
    theme = {}
    for file in paths:
        theme.update((key, value.strip().strip('"')) for key, value in theme_options(file).items())
    return theme


def write_atomic(path, text):
    path.parent.mkdir(mode=0o755, parents=True, exist_ok=True)
    if path.is_symlink():
        raise ValueError("Файл конфигурации SDDM является символической ссылкой.")
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=path.parent, delete=False) as handle:
        temporary = Path(handle.name)
        try:
            if path.exists():
                previous = path.stat()
                os.fchmod(handle.fileno(), stat.S_IMODE(previous.st_mode))
                if os.geteuid() == 0:
                    os.fchown(handle.fileno(), previous.st_uid, previous.st_gid)
            else:
                os.fchmod(handle.fileno(), 0o644)
            handle.write(text)
            handle.close()
            temporary.replace(path)
        finally:
            temporary.unlink(missing_ok=True)


def select_theme(name, etc, vendor):
    paths = config_paths(etc, vendor)
    dropin = etc / "sddm.conf.d/99-visage-store.conf"
    local = etc / "sddm.conf"
    override = any(path > dropin and "current" in theme_options(path) for path in paths if path.parent == dropin.parent)
    if not override and "current" not in theme_options(local):
        write_atomic(dropin, f"[Theme]\nCurrent={name}\n")
        return

    original = local.read_text() if local.exists() else ""
    updated = []
    in_theme = False
    written = False
    for line in original.splitlines(keepends=True):
        if section := re.match(r"^\s*\[([^\]]+)\]", line):
            if in_theme and not written:
                updated.append(f"Current={name}\n")
                written = True
            in_theme = section[1] == "Theme"
        if in_theme and re.match(r"^\s*Current\s*=", line, re.IGNORECASE):
            if not written:
                updated.append(f"Current={name}\n")
                written = True
        else:
            updated.append(line if line.endswith("\n") else line + "\n")
    if not written:
        if not in_theme:
            updated.append("\n[Theme]\n")
        updated.append(f"Current={name}\n")
    write_atomic(local, "".join(updated))


def unpack(stream, out):
    digest = sha256()
    total = 0
    with tarfile.open(fileobj=stream, mode="r|") as archive:
        for index, member in enumerate(archive):
            name = PurePosixPath(member.name)
            if index >= 4096 or name.is_absolute() or not name.parts or ".." in name.parts or not member.isfile():
                raise ValueError("Недопустимый файл темы SDDM.")
            total += member.size
            if total > 512 * 1024 * 1024:
                raise ValueError("Слишком большой файл темы.")
            dest = out / name
            dest.parent.mkdir(mode=0o755, parents=True, exist_ok=True)
            digest.update(str(name).encode() + b"\0" + member.size.to_bytes(8, "big"))
            with archive.extractfile(member) as source, dest.open("xb") as target:
                while block := source.read(256 * 1024):
                    digest.update(block)
                    target.write(block)
            dest.chmod(0o644)
    metadata = configparser.ConfigParser(interpolation=None)
    metadata.read(out / "metadata.desktop", encoding="utf-8")
    if (not metadata.has_section("SddmGreeterTheme")
            or metadata["SddmGreeterTheme"].get("MainScript", "Main.qml") != "Main.qml"
            or not (out / "Main.qml").is_file()):
        raise ValueError("Некорректная тема SDDM.")
    return digest.hexdigest()[:16]


def install(key, stream, themes=Path("/usr/share/sddm/themes"), etc=Path("/etc"),
            vendor=Path("/usr/lib/sddm/sddm.conf.d")):
    if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", key) or len(key) > 128:
        raise ValueError("Некорректное имя темы SDDM.")
    configured = effective_theme(config_paths(etc, vendor)).get("themedir", str(themes))
    if Path(configured).resolve() != themes.resolve():
        raise ValueError("SDDM настроен на нестандартную папку тем.")
    with tempfile.TemporaryDirectory(dir=themes) as directory:
        stage = Path(directory) / "theme"
        stage.mkdir(mode=0o755)
        digest = unpack(stream, stage)
        name = f"visage-store-{key}--{digest}"
        destination = themes / name
        if not destination.exists():
            stage.rename(destination)
        select_theme(name, etc, vendor)
        selected = effective_theme(config_paths(etc, vendor)).get("current")
        if selected != name or not (destination / "metadata.desktop").is_file():
            raise RuntimeError("SDDM не сохранил выбор темы.")
    return name


if __name__ == "__main__":
    try:
        if os.geteuid() != 0:
            raise RuntimeError("Для применения темы SDDM нужны права администратора.")
        os.umask(0o022)
        with open("/run/lock/visage-sddm-theme.lock", "a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            print(install(sys.argv[1], sys.stdin.buffer))
    except Exception as error:
        print(error, file=sys.stderr)
        sys.exit(1)
