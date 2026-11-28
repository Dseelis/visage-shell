#!/usr/bin/env python3
"""Resolve and install applications from the bundled AngelOS catalog."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

CATALOG = Path(__file__).resolve().parents[1] / "assets/setup/angelos-apps.json"


def lines(command):
    result = subprocess.run(command, text=True, capture_output=True, check=False)
    return result.stdout.splitlines() if result.returncode == 0 else []


def catalog():
    data = json.loads(CATALOG.read_text())
    native = Path("/usr/bin/pacman")
    flatpak = shutil.which("flatpak")
    native_installed = set(lines([native, "-Qq"])) if native.is_file() else set()
    available = {line.split()[1] for line in lines([native, "-Sl"]) if len(line.split()) >= 2} if native.is_file() else set()
    flatpak_installed = {line.strip() for line in lines([flatpak, "list", "--app", "--columns=application"])} if flatpak else set()
    native_install = shutil.which("pkexec")
    for app in data["apps"]:
        packages = app.get("pacman", [])
        if isinstance(packages, str):
            packages = [packages]
        if app["id"] == "strata":
            # The two packages are alternative editions of the same application.
            package = next((name for name in packages if name in native_installed),
                           next((name for name in packages if name in available), None))
            packages = [package] if package else []
        flatpak_ref = app.get("flatpak")
        app["installed"] = (
            (bool(packages) and native_installed.issuperset(packages))
            or flatpak_ref in flatpak_installed
            or (app["id"] == "strata" and shutil.which("strata") is not None)
        )
        app["packages"] = packages
        app["source"] = ""
        if flatpak and flatpak_ref and app.get("prefer") == "flatpak":
            app["source"] = "Flatpak"
        elif native_install and packages and available.issuperset(packages):
            app["source"] = "pacman"
        elif flatpak and flatpak_ref:
            app["source"] = "Flatpak"
    return data


def emit(event, **fields):
    print(json.dumps({"event": event, **fields}, ensure_ascii=False), flush=True)


def run(source, command):
    emit("phase", source=source)
    try:
        with subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT, text=True, errors="replace") as process:
            for line in process.stdout:
                if line.strip():
                    emit("output", text=line.strip())
            return process.wait() == 0
    except OSError as error:
        emit("output", text=str(error))
        return False


def install(ids):
    if os.geteuid() == 0:
        raise ValueError("Run setup as a regular user.")
    apps = {app["id"]: app for app in catalog()["apps"]}
    chosen = [apps[app_id] for app_id in dict.fromkeys(ids)]
    pending = [app for app in chosen if not app["installed"]]

    native = list(dict.fromkeys(package for app in pending if app["source"] == "pacman"
                                for package in app["packages"]))
    if native:
        run("pacman", ["/usr/bin/pkexec", "/usr/bin/pacman", "-Syu", "--needed", "--noconfirm", "--", *native])

    user_apps = [app for app in pending if app["source"] == "Flatpak"]
    if user_apps and run("Flatpak", ["flatpak", "remote-add", "--user", "--if-not-exists", "flathub",
                                   "https://flathub.org/repo/flathub.flatpakrepo"]):
        for app in user_apps:
            run(app["en"], ["flatpak", "install", "--user", "--noninteractive", "--or-update",
                            "flathub", app["flatpak"]])

    updated = catalog()
    installed = {app["id"] for app in updated["apps"] if app["installed"]}
    failed = [app["id"] for app in chosen if app["id"] not in installed]
    emit("done", catalog=updated, failed=failed)
    return bool(failed)


if __name__ == "__main__":
    try:
        match sys.argv[1:]:
            case ["catalog"]:
                print(json.dumps(catalog(), ensure_ascii=False))
            case ["install", *ids] if ids:
                sys.exit(install(ids))
            case _:
                raise ValueError("Expected catalog or install APP_ID …")
    except (OSError, ValueError, KeyError) as error:
        print(str(error), file=sys.stderr)
        sys.exit(2)
