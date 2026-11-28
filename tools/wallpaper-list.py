"""List the local wallpaper library with file URLs for Quickshell."""

import json
from pathlib import Path
import sys

PICTURES = Path.home() / "Pictures"
LIBRARIES = (
    PICTURES / "Wallpapers", PICTURES / "Обои", Path.home() / ".local/share/wallpapers",
    Path("/usr/share/backgrounds"), Path("/usr/share/wallpapers"),
)
SUFFIXES = {".jpg", ".jpeg", ".png", ".webp", ".avif", ".bmp", ".gif"}


def wallpapers(current, directory=""):
    files = {}
    if directory:
        folders = (Path(directory).expanduser(),)
        extra = []
    else:
        folders = LIBRARIES
        extra = sorted(PICTURES.glob("*"), key=lambda item: item.name.casefold())
        if current:
            extra.append(Path(current).expanduser().absolute())
    libraries = [path for folder in folders
                 for path in sorted(folder.rglob("*"), key=lambda item: str(item).casefold())]
    for path in libraries + extra:
        if path.suffix.lower() not in SUFFIXES or not path.is_file():
            continue
        files.setdefault(path, {"path": str(path), "url": path.as_uri(), "name": path.stem})
    return list(files.values())


if __name__ == "__main__":
    current, directory = (sys.argv[1:] + ["", ""])[:2]
    print(json.dumps(wallpapers(current, directory), ensure_ascii=False))
