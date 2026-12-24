"""Read live system counters and temperatures for Visage."""

import json
import shutil
from pathlib import Path
import time

CPU_SENSORS = {"coretemp", "k10temp", "zenpower", "cpu_thermal", "x86_pkg_temp"}
GPU_SENSORS = {"amdgpu", "nouveau", "i915", "xe", "gpu_thermal"}


def temperatures(hwmon):
    cpu, gpu = [], []
    for device in hwmon.glob("hwmon*"):
        try:
            name = (device / "name").read_text().strip()
        except OSError:
            continue
        for sensors, readings, preferred in (
            (CPU_SENSORS, cpu, ("tdie", "package", "tctl")),
            (GPU_SENSORS, gpu, ("edge", "gpu", "junction")),
        ):
            if name not in sensors:
                continue
            candidates = []
            for sensor in device.glob("temp*_input"):
                try:
                    value = int(sensor.read_text()) / 1000
                    if not -20 <= value <= 130:
                        continue
                    label_path = sensor.with_name(sensor.name.replace("_input", "_label"))
                    label = label_path.read_text().strip().lower() if label_path.is_file() else ""
                except (OSError, ValueError):
                    continue
                rank = next((i for i, term in enumerate(preferred) if term in label), len(preferred))
                candidates.append((rank, -value))
            if candidates:
                readings.append(-min(candidates)[1])

    return max(cpu, default=None), max(gpu, default=None)



def sensor(paths):
    for path in paths:
        try:
            value = int(path.read_text().strip())
        except (OSError, ValueError):
            continue
        if value >= 0:
            return value
    return None


def snapshot(proc=Path("/proc"), sysfs=Path("/sys/class")):
    ticks = list(map(int, (proc / "stat").read_text().splitlines()[0].split()[1:9]))
    memory = {}
    for line in (proc / "meminfo").read_text().splitlines():
        key, _, value = line.partition(":")
        if key in ("MemTotal", "MemAvailable"):
            memory[key] = int(value.split()[0])
    traffic = {}
    for line in (proc / "net/dev").read_text().splitlines()[2:]:
        name, _, counters = line.partition(":")
        name, fields = name.strip(), counters.split()
        if name != "lo" and len(fields) >= 9:
            traffic[name] = [int(fields[0]), int(fields[8])]
    hardware = {name: totals for name, totals in traffic.items() if (sysfs / "net" / name / "device").exists()}
    cpu_temp, gpu_temp = temperatures(sysfs / "hwmon")
    graphics = sysfs / "drm"
    channels = sorted(graphics.glob("card[0-9]*/device/hwmon/hwmon*/power1_average"))
    power = sensor(channels)
    disk = shutil.disk_usage(Path.home())
    gib = 1024 ** 3
    return {
        "gpuPercent": sensor(graphics.glob("card[0-9]*/device/gpu_busy_percent")),
        "gpuPower": power / 1_000_000 if power is not None else None,
        "fanRpm": sensor((sysfs / "hwmon").glob("hwmon*/fan*_input")),
        "diskUsedGiB": disk.used / gib,
        "diskTotalGiB": disk.total / gib,
        "memoryGiB": (memory["MemTotal"] - memory["MemAvailable"]) / 1024 ** 2,
        "time": time.monotonic(),
        "cpuTotal": sum(ticks),
        "cpuBusy": sum(ticks) - ticks[3] - ticks[4],
        "memory": round(100 * (1 - memory["MemAvailable"] / memory["MemTotal"])),
        "traffic": hardware or traffic,
        "cpuTemp": cpu_temp,
        "gpuTemp": gpu_temp,
        "uptime": int(float((proc / "uptime").read_text().split()[0])),
    }


if __name__ == "__main__":
    import sys

    if len(sys.argv) >= 2 and sys.argv[1] == "--stream":
        try:
            interval = max(0.5, float(sys.argv[2])) if len(sys.argv) >= 3 else 2.0
        except ValueError:
            interval = 2.0
        try:
            while True:
                print(json.dumps(snapshot()), flush=True)
                time.sleep(interval)
        except (BrokenPipeError, KeyboardInterrupt):
            pass
    else:
        print(json.dumps(snapshot()))
