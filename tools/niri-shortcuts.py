"""Read binding nodes from Niri's config and its includes."""

import json
import os
from pathlib import Path
import re

TOKENS = re.compile(
    r'(?P<ignored>//[^\n]*|/\*.*?\*/|\\[ \t]*(?://[^\n]*)?\r?\n)'
    r'|r(?P<hashes>\#*)".*?"(?P=hashes)|"(?:\\.|[^"\\])*"|/-'
    r'|[\n;{}=]|[^\s"{};=]+', re.DOTALL
)


def tokens(text):
    for match in TOKENS.finditer(text):
        if not match.group("ignored"):
            yield match.group()


def nodes(stream):
    header = []
    for token in stream:
        if token == "{":
            children = list(nodes(stream))
            if header and header[0] != "/-":
                yield header, children
            header = []
        elif token in ("\n", ";", "}"):
            if header and header[0] != "/-":
                yield header, []
            header = []
            if token == "}":
                break
        else:
            header.append(token)
    if header and header[0] != "/-":
        yield header, []


def string(token):
    if token.startswith('"'):
        try:
            return json.loads(token)
        except ValueError:
            return token[1:-1]
    if token.startswith('r"') or token.startswith("r#"):
        return token[token.index('"') + 1:token.rindex('"')]
    return token


def keyboard_options(children):
    for header, entries in children:
        if header[0] == "keyboard":
            for section, fields in entries:
                if section[0] == "xkb":
                    for field, _ in fields:
                        if field[0] == "options" and len(field) > 1:
                            yield from string(field[1]).split(",")


def config_nodes(path, visited):
    path = path.resolve()
    if path in visited:
        return
    visited.add(path)
    try:
        config = path.read_text()
    except FileNotFoundError:
        return
    for header, children in nodes(tokens(config)):
        if header[0] == "include" and len(header) > 1:
            yield from config_nodes(path.parent / string(header[1]), visited)
        else:
            yield header, children


def bindings(path, visited):
    for header, children in config_nodes(path, visited):
        if header[0] == "input" and "grp:alt_shift_toggle" in keyboard_options(children):
            yield {"key": "Alt+Shift", "title": "Смена раскладки", "action": "switch-layout next"}
        elif header[0] == "binds":
            for bind, actions in children:
                if not actions:
                    continue
                title = ""
                if "hotkey-overlay-title" in bind:
                    index = bind.index("hotkey-overlay-title")
                    if len(bind) > index + 2 and bind[index + 2] != "null":
                        title = string(bind[index + 2])
                action = " · ".join(" ".join(header) for header, _ in actions)
                yield {"key": string(bind[0]), "title": title or action, "action": action}


if __name__ == "__main__":
    config_home = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    config = Path(os.environ.get("NIRI_CONFIG") or config_home / "niri/config.kdl")
    entries = {entry["key"]: entry for entry in bindings(config, set())}
    print(json.dumps(list(entries.values()), ensure_ascii=False))
