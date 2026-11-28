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
MIN_HOLD = 0.18

BTN_MAP = {
    0: "a", 1: "b", 2: "x", 3: "y",
    4: "lb", 5: "rb", 6: "view", 7: "menu",
    8: "xbox", 9: "l3", 10: "r3",
}


def is_real_gamepad(js_path: str) -> bool:
    js_name = os.path.basename(js_path)
    cap_key = f"/sys/class/input/{js_name}/device/capabilities/key"
    try:
        with open(cap_key) as f:
            words = [int(w, 16) for w in f.read().strip().split()]
        word_idx = 304 // 64
        bit_idx = 304 % 64
        if len(words) > word_idx:
            return (words[len(words) - 1 - word_idx] & (1 << bit_idx)) != 0
    except (OSError, ValueError):
        pass
    return False


def get_device_label(js_path: str) -> str:
    js_name = os.path.basename(js_path)
    name_file = f"/sys/class/input/{js_name}/device/name"
    try:
        with open(name_file) as f:
            raw = f.read().strip()
            if raw:
                return raw
    except OSError:
        pass
    return js_name


def find_device(preferred_index: int):
    if preferred_index > 0:
        preferred = f"/dev/input/js{preferred_index}"
        if os.path.exists(preferred):
            return preferred
    for dev in sorted(glob.glob("/dev/input/js*")):
        if is_real_gamepad(dev):
            return dev
    return None


def read_battery():
    for entry in sorted(glob.glob("/sys/class/power_supply/*")):
        try:
            with open(os.path.join(entry, "scope")) as f:
                if f.read().strip().lower() != "device":
                    continue
            name = os.path.basename(entry).lower()
            if not any(k in name for k in ("xbox", "gip", "xpad", "hid", "gamepad", "razer")):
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
    st.update({"ts": int(time.time())})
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

        st = make_state(True, get_device_label(dev))
        raw_pressed = {k: False for k in BTN_MAP.values()}
        hold_until = {k: 0.0 for k in BTN_MAP.values()}
        emit(st)
        last_heartbeat = time.time()

        try:
            while True:
                r, _, _ = select.select([fd], [], [], 0.05)
                now = time.time()
                if not os.path.exists(dev):
                    break

                btns = st.get("buttons")
                dirty = False
                if isinstance(btns, dict):
                    for k in BTN_MAP.values():
                        want = raw_pressed.get(k, False) or (now < hold_until.get(k, 0.0))
                        if btns.get(k) != want:
                            btns.update({k: want})
                            dirty = True

                if dirty:
                    emit(st)
                    last_heartbeat = now
                elif now - last_heartbeat >= 2.0:
                    last_heartbeat = now
                    pct, charging = read_battery()
                    st.update({"battery_pct": pct, "charging": charging})
                    emit(st)

                if not r:
                    continue

                data = os.read(fd, EVENT_SIZE)
                if len(data) < EVENT_SIZE:
                    break
                _, val, etype, num = struct.unpack(EVENT_FORMAT, data)
                is_init = (etype & 0x80) != 0
                kind = etype & ~0x80

                if kind == 1:
                    bname = BTN_MAP.get(num)
                    if bname is not None:
                        pressed = (val != 0) and not is_init
                        raw_pressed.update({bname: pressed})
                        if pressed:
                            hold_until.update({bname: now + MIN_HOLD})
                            if isinstance(btns, dict) and not btns.get(bname):
                                btns.update({bname: True})
                                emit(st)
                                last_heartbeat = now
                elif kind == 2:
                    axis_val = (-32767 if num in (2, 5) else 0) if is_init else val
                    if num in (0, 1, 3, 4) and abs(axis_val) < 2500:
                        axis_val = 0
                    if num == 0:
                        st.update({"lx": round(max(-1.0, min(1.0, axis_val / 32767.0)), 3)})
                    elif num == 1:
                        st.update({"ly": round(max(-1.0, min(1.0, axis_val / 32767.0)), 3)})
                    elif num == 2:
                        st.update({"lt": round(max(0.0, min(1.0, (axis_val + 32767) / 65534.0)), 3)})
                    elif num == 3:
                        st.update({"rx": round(max(-1.0, min(1.0, axis_val / 32767.0)), 3)})
                    elif num == 4:
                        st.update({"ry": round(max(-1.0, min(1.0, axis_val / 32767.0)), 3)})
                    elif num == 5:
                        st.update({"rt": round(max(0.0, min(1.0, (axis_val + 32767) / 65534.0)), 3)})
                    elif num == 6:
                        st.update({"dx": -1 if axis_val < -16000 else (1 if axis_val > 16000 else 0)})
                    elif num == 7:
                        st.update({"dy": -1 if axis_val < -16000 else (1 if axis_val > 16000 else 0)})
                    emit(st)
                    last_heartbeat = now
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
