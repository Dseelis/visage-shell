"""Publish Caps Lock state from keyboard LEDs without opening input devices."""

from pathlib import Path
import time


def led_state():
    found = False
    for led in Path("/sys/class/leds").glob("*::capslock/brightness"):
        try:
            lit = int(led.read_text()) > 0
        except (OSError, ValueError):
            continue
        if lit:
            return True
        found = True
    return False if found else None


if __name__ == "__main__":
    previous = None
    while True:
        state = led_state()
        if state is not None and previous is not None and state != previous:
            print("on" if state else "off", flush=True)
        previous = state
        time.sleep(0.25)
