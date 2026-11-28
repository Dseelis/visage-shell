#!/usr/bin/python3
"""Visage's per-session worker supervisor."""
from datetime import datetime
import json
import os
from pathlib import Path
import re
import runpy
import signal
import shutil
import subprocess
import tempfile
import threading

from gi.repository import Gio, GLib, GLibUnix

TOOLS = Path(__file__).resolve().parent
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "my-de/appearance.json"


def night_requested(display, now):
    mode = display.get("nightMode", "off")
    if mode == "always":
        return True
    if mode != "schedule":
        return False
    start, end = display.get("nightStart", "21:00"), display.get("nightEnd", "07:00")
    if not all(isinstance(value, str) and re.fullmatch(r"([01][0-9]|2[0-3]):[0-5][0-9]", value)
               for value in (start, end)) or start == end:
        return False
    current = now.strftime("%H:%M")
    return start <= current < end if start < end else current >= start or current < end


class Worker:
    def __init__(self, operation):
        self.operation = operation
        self.argument = None
        self.process = None
        self.active = False
        self.error = ""
        self.pending = b""
        self.source = 0

    def stop(self):
        if self.source:
            GLib.source_remove(self.source)
            self.source = 0
        if self.process is None:
            return
        if self.process.poll() is None:
            self.process.terminate()
            try:
                self.process.wait(timeout=2)
            except subprocess.TimeoutExpired:
                self.process.kill()
                self.process.wait()
        self.process.stdout.close()
        self.process = None

    def update(self, argument):
        if argument != self.argument:
            self.stop()
            self.argument = argument
            self.active = False
            self.error = ""
            self.pending = b""
            if argument is not None:
                try:
                    self.process = subprocess.Popen(
                        ["/usr/bin/python3", TOOLS / "power-display.py", self.operation, str(argument)],
                        stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
                    fd = self.process.stdout.fileno()
                    os.set_blocking(fd, False)
                    self.source = GLibUnix.fd_add_full(
                        GLib.PRIORITY_DEFAULT, fd, GLib.IO_IN | GLib.IO_HUP, self.ready, None)
                except OSError as error:
                    self.error = str(error)
        if self.process is None:
            return
        self.pending += self.process.stdout.read() or b""
        lines = self.pending.split(b"\n")
        self.pending = lines.pop()
        for raw in lines:
            line = raw.decode(errors="replace").strip()
            if line == "active":
                self.active, self.error = True, ""
            elif line == "unavailable":
                self.active, self.error = False, "Night light is unavailable on the connected displays"
            elif line:
                self.error = line
        if self.process.poll() is not None:
            self.active = False
            self.error = self.error or f"{self.operation}: service exited"
            self.stop()


    def ready(self, _fd, condition, _data=None):
        if condition & GLib.IO_HUP:
            self.source = 0
        self.changed()
        return not bool(condition & GLib.IO_HUP)


def publish(path, state):
    payload = json.dumps(state, ensure_ascii=False)
    if path.is_file() and path.read_text() == payload:
        return
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as stream:
        temporary = Path(stream.name)
        try:
            stream.write(payload)
            stream.flush()
            temporary.replace(path)
        finally:
            temporary.unlink(missing_ok=True)


def main():
    socket = os.environ.get("NIRI_SOCKET")
    runtime = os.environ.get("XDG_RUNTIME_DIR")
    if not socket or not runtime:
        return
    status = Path(runtime) / "visage-core.json"
    config_snapshot = Path(runtime) / "visage-settings.json"
    transport = runpy.run_path(str(TOOLS / "core-ipc.py"))
    settings = runpy.run_path(str(TOOLS / "core-settings.py"))
    try:
        settings["SERVICES"]["recover_output"]()
    except (OSError, RuntimeError, ValueError) as error:
        print(f"Display recovery: {error}", flush=True)
    server = transport["Server"](settings["dispatch"])
    threading.Thread(target=server.serve_forever, daemon=True).start()
    night, lid = Worker("night-light"), Worker("lid")
    configuration = {}
    clipboard = []
    loop = GLib.MainLoop()

    def update():
        if not Path(socket).is_socket():
            loop.quit()
            return False
        display = configuration.get("display", {})
        if not isinstance(display, dict):
            display = {}
        power = configuration.get("power", {})
        if not isinstance(power, dict):
            power = {}
        requested = night_requested(display, datetime.now())
        temperature = display.get("temperature", 3400)
        if not isinstance(temperature, int) or not 2000 <= temperature <= 6500:
            temperature = 3400
        lid_mode = power.get("lidMode", "system")
        night.update(temperature if requested else None)
        lid.update(lid_mode if lid_mode in ("ignore", "suspend", "hibernate") else None)
        publish(status, {"nightRequested": requested, "nightActive": night.active,
                         "nightError": night.error, "lidActive": lid.active, "lidError": lid.error})
        return True

    def stop_clipboard():
        for process in clipboard:
            if process.poll() is None:
                process.terminate()
        clipboard.clear()

    def load_config():
        nonlocal configuration
        try:
            configuration = settings["configuration"]()
            publish(config_snapshot, configuration)
        except (OSError, ValueError) as error:
            print(f"Settings: {error}", flush=True)
        options = configuration.get("clipboard", {})
        if not isinstance(options, dict) or options.get("privateMode", True):
            stop_clipboard()
        elif not clipboard and shutil.which("wl-paste"):
            for kind in ("text", "image"):
                clipboard.append(subprocess.Popen(["wl-paste", "--type", kind, "--watch",
                    "/usr/bin/python3", TOOLS / "clipboard-store.py", kind]))
        update()

    def changed(_monitor, path, other, _event):
        names = [item.get_basename() for item in (path, other) if item]
        directory = path.get_parent()
        if CONFIG.name in names or (directory and directory.get_path() == str(settings["STORE"]["MODULES"])):
            load_config()
        if Path(socket).name in names:
            update()

    CONFIG.parent.mkdir(parents=True, exist_ok=True)
    settings["STORE"]["MODULES"].mkdir(parents=True, exist_ok=True)
    monitors = [Gio.File.new_for_path(str(directory)).monitor_directory(Gio.FileMonitorFlags.WATCH_MOVES)
                for directory in {CONFIG.parent, Path(socket).parent, settings["STORE"]["MODULES"]}]
    for monitor in monitors:
        monitor.connect("changed", changed)

    def stop(_data=None):
        loop.quit()
        return False

    GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, stop, None)
    # Clock transitions are checked once a minute. Worker output and config are event-driven.
    GLib.timeout_add_seconds(30, update)
    for worker in (night, lid):
        worker.changed = update
    try:
        load_config()
        loop.run()
    finally:
        try:
            settings["SERVICES"]["rollback_output"]()
        except (OSError, RuntimeError, ValueError) as error:
            print(f"Display rollback: {error}", flush=True)
        stop_clipboard()
        night.stop()
        lid.stop()
        server.shutdown()
        server.server_close()
        server.path.unlink(missing_ok=True)
        status.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
