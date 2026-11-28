#!/usr/bin/env python3
import glob
import json
import os
import struct
import sys
import time

JS_EVENT_BUTTON = 0x01
JS_EVENT_AXIS = 0x02
JS_EVENT_INIT = 0x80
EVENT_FORMAT = "IhBB"
EVENT_SIZE = struct.calcsize(EVENT_FORMAT)

BUTTON_NAMES = {
    0: "a",
    1: "b",
    2: "x",
    3: "y",
    4: "lb",
    5: "rb",
    6: "view",
    7: "menu",
    8: "xbox",
    9: "l3",
    10: "r3",
}


def find_device(preferred_index: int) -> str | None:
    preferred = f"/dev/input/js{preferred_index}"
    if os.path.exists(preferred):
        return preferred
    devices = sorted(glob.glob("/dev/input/js*"))
    return devices[0] if devices else None


def emit(state: dict) -> None:
    sys.stdout.write(json.dumps(state, separators=(",", ":")) + "\n")
    sys.stdout.flush()


def new_state(connected: bool, device: str = "") -> dict:
    return {
        "connected": connected,
        "device": device,
        "buttons": {name: False for name in BUTTON_NAMES.values()},
        "lx": 0.0,
        "ly": 0.0,
        "rx": 0.0,
        "ry": 0.0,
        "lt": 0.0,
        "rt": 0.0,
        "dx": 0,
        "dy": 0,
    }


def main() -> None:
    preferred = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    emit(new_state(False))

    while True:
        dev_path = find_device(preferred)
        if not dev_path:
            time.sleep(1.0)
            continue

        try:
            fd = os.open(dev_path, os.O_RDONLY)
        except OSError:
            time.sleep(1.0)
            continue

        state = new_state(True, os.path.basename(dev_path))
        emit(state)

        try:
            while True:
                data = os.read(fd, EVENT_SIZE)
                if len(data) < EVENT_SIZE:
                    break
                _, value, ev_type, number = struct.unpack(EVENT_FORMAT, data)
                kind = ev_type & ~JS_EVENT_INIT
                dirty = False

                if kind == JS_EVENT_BUTTON:
                    name = BUTTON_NAMES.get(number)
                    if name is not None:
                        pressed = value != 0
                        if state["buttons"][name] != pressed:
                            state["buttons"][name] = pressed
                            dirty = True
                elif kind == JS_EVENT_AXIS:
                    if number == 0:
                        state["lx"] = round(max(-1.0, min(1.0, value / 32767.0)), 3)
                        dirty = True
                    elif number == 1:
                        state["ly"] = round(max(-1.0, min(1.0, value / 32767.0)), 3)
                        dirty = True
                    elif number == 2:
                        state["lt"] = round(max(0.0, min(1.0, (value + 32767) / 65534.0)), 3)
                        dirty = True
                    elif number == 3:
                        state["rx"] = round(max(-1.0, min(1.0, value / 32767.0)), 3)
                        dirty = True
                    elif number == 4:
                        state["ry"] = round(max(-1.0, min(1.0, value / 32767.0)), 3)
                        dirty = True
                    elif number == 5:
                        state["rt"] = round(max(0.0, min(1.0, (value + 32767) / 65534.0)), 3)
                        dirty = True
                    elif number == 6:
                        state["dx"] = -1 if value < -16000 else (1 if value > 16000 else 0)
                        dirty = True
                    elif number == 7:
                        state["dy"] = -1 if value < -16000 else (1 if value > 16000 else 0)
                        dirty = True

                if dirty:
                    emit(state)
        except OSError:
            pass
        finally:
            try:
                os.close(fd)
            except OSError:
                pass
            emit(new_state(False))
            time.sleep(0.5)


if __name__ == "__main__":
    main()
