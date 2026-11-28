"""Resolve timed lyrics from embedded metadata, a local LRC file, or LRCLIB."""

import json
from pathlib import Path
import re
import sys
from urllib.error import HTTPError
from urllib.parse import unquote, urlencode, urlsplit
from urllib.request import Request, urlopen

MAX_BYTES = 512 * 1024
TIME = r"([0-9]+):([0-5][0-9])(?:[.:]([0-9]{1,3}))?"
LINE_TIME = re.compile(r"\[" + TIME + r"\]")
WORD_TIME = re.compile(r"<" + TIME + r">")
OFFSET = re.compile(r"(?im)^\s*\[offset:\s*([+-]?[0-9]+)\s*\]")


def timestamp(match):
    minutes, seconds, fraction = match.groups()
    return int(minutes) * 60 + int(seconds) + (int(fraction) / 10 ** len(fraction) if fraction else 0)


def parse_lrc(text):
    shift = OFFSET.search(text)
    offset = int(shift[1]) / 1000 if shift else 0
    lines = {}
    for raw in text.splitlines():
        times = []
        cursor = 0
        raw = raw.strip().lstrip("\ufeff")
        while match := LINE_TIME.match(raw, cursor):
            times.append(timestamp(match))
            cursor = match.end()
        if not times:
            continue
        content = raw[cursor:].strip()
        parts = []
        cursor = 0
        word_start = times[0]
        for mark in WORD_TIME.finditer(content):
            if mark.start() > cursor:
                parts.append((word_start, content[cursor:mark.start()]))
            cursor = mark.end()
            word_start = timestamp(mark)
        if cursor < len(content):
            parts.append((word_start, content[cursor:]))
        text = "".join(part for _, part in parts)
        for start in times:
            steps = [[max(0, time + start - times[0] - offset), part] for time, part in parts]
            lines[max(0, start - offset)] = {
                "text": text,
                "words": steps if len(steps) > 1 else [],
            }
    return [{"time": time, **lines[time]} for time in sorted(lines)]


def local_lrc(url):
    target = urlsplit(url)
    if target.scheme != "file" or target.netloc not in ("", "localhost"):
        return ""
    try:
        path = Path(unquote(target.path)).with_suffix(".lrc")
        if not path.is_file():
            return ""
        with path.open("rb") as stream:
            return stream.read(MAX_BYTES).decode("utf-8-sig", errors="replace")
    except (OSError, ValueError):
        return ""


def lookup(track):
    embedded = parse_lrc(track.get("embedded", ""))
    if any(line["text"] for line in embedded):
        return embedded
    local = parse_lrc(local_lrc(track.get("url", "")))
    if any(line["text"] for line in local):
        return local
    title, artist = track.get("title", "").strip(), track.get("artist", "").strip()
    if not title or not artist:
        return []
    params = {"track_name": title, "artist_name": artist}
    if album := track.get("album", "").strip():
        params["album_name"] = album
    duration = track.get("duration") or 0
    if 1 <= duration <= 3600:
        params["duration"] = round(duration)
    request = Request("https://lrclib.net/api/get?" + urlencode(params),
                      headers={"User-Agent": "VisageShell/1.0 (synced bar lyrics)",
                               "Accept": "application/json"})
    try:
        with urlopen(request, timeout=5) as response:
            payload = response.read(MAX_BYTES + 1)
    except HTTPError as error:
        if error.code == 404:
            return []
        raise
    if len(payload) > MAX_BYTES:
        return []
    record = json.loads(payload)
    lyrics = record.get("syncedLyrics") if isinstance(record, dict) else None
    return parse_lrc(lyrics) if isinstance(lyrics, str) else []


if __name__ == "__main__":
    try:
        print(json.dumps(lookup(json.loads(sys.argv[1])), ensure_ascii=False))
    except (OSError, TypeError, ValueError, KeyError) as error:
        print(error, file=sys.stderr)
        sys.exit(1)
