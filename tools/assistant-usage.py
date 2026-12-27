"""Summarize today's local token usage without exposing transcript contents."""

from datetime import date, datetime, time
import json
import os
from pathlib import Path
import sys

HOME = Path.home()
PROVIDERS = {
    "codex": Path(os.environ.get("CODEX_HOME") or HOME / ".codex") / "sessions",
    "claude": Path(os.environ.get("CLAUDE_CONFIG_DIR") or HOME / ".claude") / "projects",
}
CLAUDE_LIMITS = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config") / "Claude/plan-usage-history.json"
CHUNK_BYTES = 128 * 1024


def recent_files(root, pattern, cutoff):
    for path in root.rglob(pattern):
        try:
            if path.stat().st_mtime >= cutoff:
                yield path
        except OSError:
            continue


def reversed_lines(path):
    with path.open("rb") as stream:
        position = stream.seek(0, os.SEEK_END)
        pending = b""
        while position:
            size = min(position, CHUNK_BYTES)
            position -= size
            stream.seek(position)
            pending, *lines = (stream.read(size) + pending).split(b"\n")
            yield from reversed(lines)
        if pending:
            yield pending


def events(path, marker):
    try:
        for line in reversed_lines(path):
            if marker not in line:
                continue
            try:
                event = json.loads(line)
                stamp = event.get("timestamp")
                if isinstance(stamp, str):
                    yield datetime.fromisoformat(stamp.replace("Z", "+00:00")).timestamp(), event
            except (ValueError, AttributeError, TypeError):
                continue
    except OSError:
        pass


def count(usage, key):
    value = usage.get(key, 0)
    return max(0, value) if type(value) is int else 0


def codex_usage(root, cutoff, now):
    totals = [0, 0, 0]
    available = False
    latest_limits = (0, None)
    history_cutoff = min(cutoff, now - 7 * 86400)
    for path in recent_files(root, "rollout-*.jsonl", history_cutoff):
        latest = baseline = None
        seen_limits = False
        for stamp, event in events(path, b'"token_count"'):
            if stamp < history_cutoff:
                break
            payload = event.get("payload")
            if event.get("type") != "event_msg" or not isinstance(payload, dict) or payload.get("type") != "token_count":
                continue
            info = payload.get("info")
            usage = info.get("total_token_usage") if isinstance(info, dict) else None
            if stamp < cutoff:
                if baseline is None and isinstance(usage, dict):
                    baseline = usage
            elif latest is None and isinstance(usage, dict):
                latest = usage
            limits = payload.get("rate_limits")
            if isinstance(limits, dict) and limits.get("limit_id") in (None, "codex"):
                seen_limits = True
                if stamp > latest_limits[0]:
                    latest_limits = (stamp, limits)
            if stamp < cutoff and seen_limits and (latest is None or baseline is not None):
                break
        if latest is not None:
            available = True
            baseline = baseline or {}
            keys = ("input_tokens", "cached_input_tokens", "output_tokens")
            used, cached, output = (max(0, count(latest, key) - count(baseline, key)) for key in keys)
            cached = min(used, cached)
            totals[0] += used - cached
            totals[1] += cached
            totals[2] += output

    meters = []
    plan = None
    snapshot = latest_limits[1]
    if isinstance(snapshot, dict):
        plan_type = snapshot.get("plan_type")
        if isinstance(plan_type, str) and plan_type:
            plan = plan_type
        for label in ("primary", "secondary"):
            window = snapshot.get(label)
            if not isinstance(window, dict):
                continue
            used, minutes, reset = (window.get(key) for key in ("used_percent", "window_minutes", "resets_at"))
            if type(used) in (int, float) and 0 <= used and type(minutes) is int and minutes > 0:
                if type(reset) in (int, float) and reset > now:
                    meters.append({"minutes": minutes, "remaining": max(0, 100 - used), "resets_at": reset})
    return available, totals, sorted(meters, key=lambda item: item["minutes"]), plan


def claude_usage(root, cutoff):
    messages = {}
    for path in recent_files(root, "*.jsonl", cutoff):
        for stamp, event in events(path, b'"assistant"'):
            if stamp < cutoff:
                break
            message = event.get("message")
            if event.get("type") != "assistant" or not isinstance(message, dict):
                continue
            usage = message.get("usage")
            if not isinstance(usage, dict) or not usage:
                continue
            identifier = message.get("id") or event.get("uuid")
            if not isinstance(identifier, str) or stamp <= messages.get(identifier, (0, ()))[0]:
                continue
            messages[identifier] = (stamp, (
                count(usage, "input_tokens") + count(usage, "cache_creation_input_tokens"),
                count(usage, "cache_read_input_tokens"),
                count(usage, "output_tokens"),
            ))
    totals = [sum(entry[1][index] for entry in messages.values()) for index in range(3)]
    return bool(messages), totals, []


def claude_limits(path, now):
    try:
        samples = json.loads(path.read_text()).get("samples", [])
    except (OSError, ValueError, AttributeError):
        return []
    if not isinstance(samples, list):
        return []
    meters = []
    for label, minutes in (("five_hour", 300), ("seven_day", 10080)):
        for sample in reversed(samples):
            usage = sample.get("u") if isinstance(sample, dict) else None
            window = usage.get(label) if isinstance(usage, dict) else None
            if not isinstance(window, dict):
                continue
            try:
                reset = datetime.fromisoformat(window["resets_at"].replace("Z", "+00:00")).timestamp()
                used = window["utilization"]
            except (KeyError, ValueError, TypeError, AttributeError):
                continue
            if reset > now and type(used) in (int, float) and 0 <= used:
                meters.append({"minutes": minutes, "remaining": max(0, 100 - used), "resets_at": reset})
            break
    return meters


def usage(provider):
    now = datetime.now()
    cutoff = datetime.combine(date.today(), time.min).timestamp()
    root = PROVIDERS[provider]
    plan = None
    if provider == "codex":
        available, totals, meters, plan = codex_usage(root, cutoff, now.timestamp())
    else:
        available, totals, meters = claude_usage(root, cutoff)
        meters = claude_limits(CLAUDE_LIMITS, now.timestamp())
    return {"available": available, "input": totals[0], "cached": totals[1],
            "output": totals[2], "tokens": sum(totals), "limits": meters, "plan": plan}


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in PROVIDERS:
        sys.exit("Usage: assistant-usage.py codex|claude")
    print(json.dumps(usage(sys.argv[1])))
