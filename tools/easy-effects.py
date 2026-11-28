"""Manage the Flatpak EasyEffects process and Visage's output preset."""

import json
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import sys
import time

DESKTOP = runpy.run_path(str(Path(__file__).with_name("desktop-settings.py")))
APP_ID = "com.github.wwmm.easyeffects"
PRESET = "Visage Equalizer"
FREQUENCIES = (31, 63, 125, 250, 500, 1000, 2000, 4000, 8000, 16000)
PRESET_DIR = Path.home() / ".var/app" / APP_ID / "data/easyeffects/output"
RUNTIME = Path(os.environ.get("XDG_RUNTIME_DIR") or DESKTOP["CONFIG"] / "my-de")
MANAGED = RUNTIME / "visage-easy-effects"


def command(*args, timeout=8):
    return subprocess.run(["flatpak", *args], capture_output=True, text=True, timeout=timeout)


def available():
    return bool(shutil.which("flatpak")) and command("info", APP_ID).returncode == 0


def running():
    result = command("ps", "--columns=application")
    if result.returncode:
        raise RuntimeError(result.stderr.strip())
    return APP_ID in result.stdout.splitlines()


def wait_running(wanted, seconds):
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        if running() == wanted:
            return True
        time.sleep(0.1)
    return running() == wanted


def start(show=False):
    if not show and running():
        return
    RUNTIME.mkdir(parents=True, exist_ok=True)
    MANAGED.touch()
    log = RUNTIME / "visage-easy-effects.log"
    args = ["flatpak", "run", APP_ID, "--service-mode"]
    if not show:
        args += ["--hide-window"]
    with log.open("w") as output:
        subprocess.Popen(args, stdout=output, stderr=output, stdin=subprocess.DEVNULL, start_new_session=True)
    if not wait_running(True, 4):
        detail = log.read_text().strip()
        raise RuntimeError(detail.splitlines()[-1] if detail else "Не удалось запустить EasyEffects")


def stop():
    if running():
        try:
            command("run", APP_ID, "--quit", timeout=5)
        except subprocess.TimeoutExpired:
            pass
        if not wait_running(False, 3):
            result = command("kill", APP_ID)
            if not wait_running(False, 2):
                raise RuntimeError(result.stderr.strip() or "Не удалось остановить EasyEffects")
    MANAGED.unlink(missing_ok=True)


def preset(gains):
    if not isinstance(gains, list) or len(gains) != len(FREQUENCIES) or any(
        type(gain) not in (int, float) or not -12 <= gain <= 12 for gain in gains
    ):
        raise ValueError("Эквалайзер принимает 10 значений от −12 до 12 дБ")

    channel = {
        f"band{index}": {"type": "Bell", "frequency": frequency, "gain": gain, "q": 1.4}
        for index, (frequency, gain) in enumerate(zip(FREQUENCIES, gains))
    }
    plugin = "equalizer#0"
    equalizer = {"bypass": False, "input-gain": -max(0, *gains), "output-gain": 0,
                 "num-bands": len(gains), "split-channels": False, "left": channel, "right": channel}
    return {"output": {"blocklist": [], "plugins_order": [plugin], plugin: equalizer}}


def apply(gains):
    document = preset(gains)
    PRESET_DIR.mkdir(parents=True, exist_ok=True)
    DESKTOP["atomic_write"](PRESET_DIR / f"{PRESET}.json", json.dumps(document, indent=2) + "\n")
    start()
    # Flatpak exposes the process before EasyEffects finishes opening its local socket.
    for attempt in range(4):
        result = command("run", APP_ID, "--load-preset", PRESET)
        check = command("run", APP_ID, "--last-loaded-preset", "output")
        if result.returncode == 0 and check.returncode == 0 and PRESET in check.stdout.splitlines():
            return
        if attempt < 3:
            time.sleep(0.35)
    raise RuntimeError(result.stderr.strip() or "Не удалось применить профиль EasyEffects")


def settings(action, encoded=""):
    installed = available()
    if not installed and action in {"start", "open", "apply"}:
        raise RuntimeError("Flatpak EasyEffects не установлен")
    if installed:
        if action == "start":
            start()
        elif action == "open":
            start(show=True)
        elif action == "stop" or (action == "sync-off" and MANAGED.exists()):
            stop()
        elif action == "apply":
            apply(json.loads(encoded))
    return {"available": installed, "processing": installed and running()}


if __name__ == "__main__":
    try:
        _, operation, action, *arguments = sys.argv
        if operation != "easy-effects" or action not in {"start", "open", "stop", "sync-off", "status", "apply"}:
            raise ValueError("Unknown EasyEffects action")
        print(json.dumps(settings(action, *arguments)))
    except (OSError, RuntimeError, ValueError, subprocess.TimeoutExpired) as error:
        sys.exit(str(error))
