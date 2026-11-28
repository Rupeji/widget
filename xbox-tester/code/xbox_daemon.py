#!/usr/bin/env python3
import glob
import json
import os
import select
import struct
import sys
import time

EVENT_FORMAT = "IhBB"
EVENT_SIZE = struct.calcsize(EVENT_FORMAT)

BTN_MAP = {
    0: "a", 1: "b", 2: "x", 3: "y",
    4: "lb", 5: "rb", 6: "view", 7: "menu",
    8: "xbox", 9: "l3", 10: "r3",
}


def find_device(preferred_index: int):
    preferred = f"/dev/input/js{preferred_index}"
    if os.path.exists(preferred):
        return preferred
    devs = sorted(glob.glob("/dev/input/js*"))
    return devs.pop(0) if devs else None


def read_battery():
    for entry in sorted(glob.glob("/sys/class/power_supply/*")):
        try:
            with open(os.path.join(entry, "scope")) as f:
                if f.read().strip().lower() != "device":
                    continue
            name = os.path.basename(entry).lower()
            if not any(k in name for k in ("xbox", "gip", "xpad", "hid", "gamepad")):
                continue
            pct = -1
            cap_path = os.path.join(entry, "capacity")
            if os.path.exists(cap_path):
                with open(cap_path) as f:
                    pct = max(0, min(100, int(f.read().strip())))
            charging = False
            st_path = os.path.join(entry, "status")
            if os.path.exists(st_path):
                with open(st_path) as f:
                    charging = f.read().strip().lower() == "charging"
            return pct, charging
        except (OSError, ValueError):
            continue
    return -1, False


def make_state(connected: bool, device: str = ""):
    pct, charging = read_battery() if connected else (-1, False)
    return {
        "connected": connected,
        "device": device,
        "battery_pct": pct,
        "charging": charging,
        "ts": int(time.time()),
        "buttons": {k: False for k in BTN_MAP.values()},
        "lx": 0.0, "ly": 0.0,
        "rx": 0.0, "ry": 0.0,
        "lt": 0.0, "rt": 0.0,
        "dx": 0, "dy": 0,
    }


def emit(st):
    st["ts"] = int(time.time())
    sys.stdout.write(json.dumps(st, separators=(",", ":")) + "\n")
    sys.stdout.flush()


def main():
    pref = int(sys.argv.pop(1)) if len(sys.argv) > 1 else 0
    emit(make_state(False))

    while True:
        dev = find_device(pref)
        if not dev:
            time.sleep(1.0)
            continue

        try:
            fd = os.open(dev, os.O_RDONLY)
        except OSError:
            time.sleep(1.0)
            continue

        st = make_state(True, os.path.basename(dev))
        emit(st)
        last_bat_poll = time.time()

        try:
            while True:
                r, _, _ = select.select([fd], [], [], 1.0)
                now = time.time()
                if now - last_bat_poll >= 5.0:
                    last_bat_poll = now
                    pct, charging = read_battery()
                    if pct != st["battery_pct"] or charging != st["charging"] or not r:
                        st["battery_pct"] = pct
                        st["charging"] = charging
                        emit(st)
                if not r:
                    continue

                data = os.read(fd, EVENT_SIZE)
                if len(data) < EVENT_SIZE:
                    break
                _, val, etype, num = struct.unpack(EVENT_FORMAT, data)
                kind = etype & ~0x80
                dirty = False

                if kind == 1:
                    bname = BTN_MAP.get(num)
                    if bname is not None:
                        pressed = val != 0
                        if st["buttons"][bname] != pressed:
                            st["buttons"][bname] = pressed
                            dirty = True
                elif kind == 2:
                    if num == 0:
                        st["lx"] = round(max(-1.0, min(1.0, val / 32767.0)), 3)
                        dirty = True
                    elif num == 1:
                        st["ly"] = round(max(-1.0, min(1.0, val / 32767.0)), 3)
                        dirty = True
                    elif num == 2:
                        st["lt"] = round(max(0.0, min(1.0, (val + 32767) / 65534.0)), 3)
                        dirty = True
                    elif num == 3:
                        st["rx"] = round(max(-1.0, min(1.0, val / 32767.0)), 3)
                        dirty = True
                    elif num == 4:
                        st["ry"] = round(max(-1.0, min(1.0, val / 32767.0)), 3)
                        dirty = True
                    elif num == 5:
                        st["rt"] = round(max(0.0, min(1.0, (val + 32767) / 65534.0)), 3)
                        dirty = True
                    elif num == 6:
                        st["dx"] = -1 if val < -16000 else (1 if val > 16000 else 0)
                        dirty = True
                    elif num == 7:
                        st["dy"] = -1 if val < -16000 else (1 if val > 16000 else 0)
                        dirty = True

                if dirty:
                    emit(st)
        except OSError:
            pass
        finally:
            try:
                os.close(fd)
            except OSError:
                pass
            emit(make_state(False))
            time.sleep(0.5)


if __name__ == "__main__":
    main()
