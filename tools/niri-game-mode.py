"""Adapt AngelOS's niri-game-mode to Visage Shell and stock Niri."""

import fcntl
import json
import os
import re
import runpy
import signal
import socket
import subprocess
import sys
import time
from pathlib import Path

from gi.repository import Gio, GLib, GLibUnix


STEAM_WINDOW = re.compile(r"steam[_-]app[_-]\d+", re.IGNORECASE)
GAME_CLIENTS = {"steam", "com.valvesoftware.steam", "lutris", "net.lutris.lutris",
                "heroic", "com.heroicgameslauncher.hgl", "prismlauncher",
                "org.prismlauncher.prismlauncher", "gamescope", "bottles", "com.usebottles.bottles"}

INACTIVE = "// Managed by Visage Shell's niri-game-mode.\n"
EFFECTS_OFF = INACTIVE + """\
animations { off; }

window-rule {
    opacity 1.0
    geometry-corner-radius 0
    clip-to-geometry false
    background-effect {
        blur false
        xray false
    }
}

layer-rule {
    match namespace="^(quickshell|visage-)"
    background-effect {
        blur false
        xray false
    }
}
"""


def is_game(app_id, pid):
    key = app_id.casefold().removesuffix(".desktop")
    if key in GAME_CLIENTS:
        return False
    if STEAM_WINDOW.fullmatch(key) or key in {"minecraft", "net.minecraft.client.main.main"}:
        return True
    if isinstance(pid, int) and pid > 0:
        try:
            environment = Path(f"/proc/{pid}/environ").read_bytes()
        except OSError:
            pass
        else:
            if re.search(rb"(?:^|\0)SteamAppId=[1-9]\d*(?:\0|$)", environment):
                return True
    if not key:
        return False
    for app in Gio.AppInfo.get_all():
        desktop_id = (app.get_id() or "").casefold().removesuffix(".desktop")
        window_class = (app.get_startup_wm_class() or "").casefold()
        if key in (desktop_id, window_class) and desktop_id not in GAME_CLIENTS:
            if "Game" in (app.get_categories() or "").split(";"):
                return True
    return False


class Windows:
    def __init__(self):
        self.windows = {}
        self.workspaces = {}
        self.outputs = {}
        self.overview = False
        self.focused_id = None
        self.game_identity = None
        self.game_focused = False

    def feed(self, name, event):
        if name == "WindowsChanged":
            self.windows = {window["id"]: window for window in event["windows"]}
            self.focused_id = next((window["id"] for window in self.windows.values() if window.get("is_focused")), None)
        elif name == "WindowOpenedOrChanged":
            window = event["window"]
            self.windows[window["id"]] = window
            if window.get("is_focused"):
                self.focused_id = window["id"]
        elif name == "WindowFocusChanged":
            self.focused_id = event["id"]
        elif name == "WindowClosed":
            self.windows.pop(event["id"], None)
        elif name == "WindowLayoutsChanged":
            for identifier, layout in event["changes"]:
                if identifier in self.windows:
                    self.windows[identifier]["layout"] = layout
        elif name == "WorkspacesChanged":
            self.workspaces = {workspace["id"]: workspace for workspace in event["workspaces"]}
        elif name == "WorkspaceActivated" and event["id"] in self.workspaces:
            output = self.workspaces[event["id"]]["output"]
            for workspace in self.workspaces.values():
                if workspace["output"] == output:
                    workspace["is_active"] = workspace["id"] == event["id"]
        elif name == "WorkspaceActiveWindowChanged" and event["workspace_id"] in self.workspaces:
            self.workspaces[event["workspace_id"]]["active_window_id"] = event["active_window_id"]
        elif name == "OverviewOpenedOrClosed":
            self.overview = event["is_open"]
        else:
            return False
        return True

    def focused_game(self):
        window = self.windows.get(self.focused_id) if not self.overview else None
        if not window:
            self.game_identity = None
            return False
        identity = (window["id"], window.get("app_id") or "", window.get("pid"))
        if identity != self.game_identity:
            self.game_identity = identity
            self.game_focused = is_game(identity[1], identity[2])
        return self.game_focused

    def fullscreen_outputs(self):
        if self.overview:
            return []
        outputs = set()
        for workspace in self.workspaces.values():
            if not workspace["is_active"]:
                continue
            window = self.windows.get(workspace.get("active_window_id"), {})
            logical = self.outputs.get(workspace["output"], {}).get("logical")
            size = (window.get("layout") or {}).get("tile_size")
            if (logical and size and abs(size[0] - logical["width"]) <= 2
                    and abs(size[1] - logical["height"]) <= 2):
                outputs.add(workspace["output"])
        return sorted(outputs)


class GameMode:
    def __init__(self, socket_path, desktop):
        self.socket_path = socket_path
        self.desktop = desktop
        self.config = desktop["NIRI"]
        self.include = self.config.with_name("visage-game-mode.kdl")
        self.marker = f'include "{self.include.name}"'
        self.enabled = self.marker in self.config.read_text() if self.config.is_file() else False
        self.windows = Windows()
        self.connection = None
        self.stream_source = self.reconnect_source = 0
        self.buffer = b""
        self.effects = False
        self.effects_timer = 0
        self.playback_state = None

    def start(self):
        if self.enabled:
            self.apply_effects(False)
        self.publish_playback([])
        self.connect()

    def connect(self):
        self.reconnect_source = 0
        self.connection = socket.socket(socket.AF_UNIX)
        try:
            self.connection.settimeout(1)
            self.connection.connect(self.socket_path)
            self.connection.sendall(b'"EventStream"\n')
            self.connection.setblocking(False)
        except OSError as error:
            print(f"niri-game-mode: {error}", file=sys.stderr, flush=True)
            self.disconnect()
            self.reconnect_source = GLib.timeout_add_seconds(2, self.connect)
            return GLib.SOURCE_REMOVE
        self.stream_source = GLibUnix.fd_add_full(
            GLib.PRIORITY_DEFAULT, self.connection.fileno(),
            GLib.IO_IN | GLib.IO_HUP | GLib.IO_ERR, self.read_events, None,
        )
        return GLib.SOURCE_REMOVE

    def disconnect(self):
        for attribute in ("stream_source", "reconnect_source", "effects_timer"):
            source = getattr(self, attribute)
            if source:
                GLib.source_remove(source)
                setattr(self, attribute, 0)
        if self.connection is not None:
            self.connection.close()
            self.connection = None
        self.buffer = b""
        self.windows = Windows()

    def stop(self):
        self.disconnect()
        if self.enabled:
            self.apply_effects(False)
        self.publish_playback([])

    def publish_playback(self, fullscreen_outputs):
        state = {"fullscreenOutputs": fullscreen_outputs, "gameMode": self.effects,
                 "focusedGame": self.windows.focused_game()}
        if state != self.playback_state:
            self.playback_state = state
            print(json.dumps(state), flush=True)

    def read_events(self, _fd, condition, _data):
        try:
            chunk = self.connection.recv(65536) if condition & GLib.IO_IN else b""
        except BlockingIOError:
            return GLib.SOURCE_CONTINUE
        except OSError:
            chunk = b""
        if not chunk:
            self.stream_source = 0
            self.stop()
            self.reconnect_source = GLib.timeout_add_seconds(2, self.connect)
            return GLib.SOURCE_REMOVE

        *lines, self.buffer = (self.buffer + chunk).split(b"\n")
        refresh_outputs = False
        changed = False
        for line in lines:
            event = json.loads(line)
            name, body = next(iter(event.items()))
            changed |= self.windows.feed(name, body)
            refresh_outputs |= name in ("ConfigLoaded", "WorkspacesChanged")
        if refresh_outputs:
            try:
                self.windows.outputs = json.loads(
                    self.desktop["run"]("niri", "msg", "--json", "outputs"))
            except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
                print(f"niri-game-mode: {error}", file=sys.stderr, flush=True)
        if changed or refresh_outputs:
            fullscreen = self.windows.fullscreen_outputs()
            self.publish_playback(fullscreen)
            if self.enabled:
                self.schedule_effects(bool(fullscreen))
        return GLib.SOURCE_CONTINUE

    def schedule_effects(self, active):
        if active == self.effects:
            if self.effects_timer:
                GLib.source_remove(self.effects_timer)
                self.effects_timer = 0
        elif not self.effects_timer:
            def apply():
                self.effects_timer = 0
                self.apply_effects(active)
                self.publish_playback(self.windows.fullscreen_outputs())
                return GLib.SOURCE_REMOVE

            self.effects_timer = GLib.timeout_add(300 if active else 600, apply)

    def apply_effects(self, active):
        content = EFFECTS_OFF if active else INACTIVE
        try:
            config = self.config.read_text()
            if self.marker not in config:
                self.effects = False
                return
            if not self.include.is_file() or self.include.read_text() != content:
                self.desktop["write_niri_include"](self.include, config, content)
            self.effects = active
        except (OSError, RuntimeError, subprocess.SubprocessError) as error:
            print(f"niri-game-mode: {error}", file=sys.stderr, flush=True)


def main():
    socket_path = os.environ.get("NIRI_SOCKET")
    runtime = os.environ.get("XDG_RUNTIME_DIR")
    if not socket_path or not runtime:
        return
    desktop = runpy.run_path(str(Path(__file__).with_name("desktop-settings.py")))
    game_mode = GameMode(socket_path, desktop)

    with (Path(runtime) / "visage-game-mode.lock").open("a") as lock:
        deadline = time.monotonic() + 2
        while True:
            try:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                if time.monotonic() >= deadline:
                    return
                time.sleep(0.05)
        loop = GLib.MainLoop()

        def stop(_data):
            loop.quit()
            return GLib.SOURCE_REMOVE

        for signum in (signal.SIGTERM, signal.SIGINT):
            GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, signum, stop, None)
        try:
            game_mode.start()
            loop.run()
        finally:
            game_mode.stop()


if __name__ == "__main__":
    main()
