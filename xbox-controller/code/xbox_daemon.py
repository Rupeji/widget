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
MIN_HOLD = 0.22

BTN_MAP = {
    0: "btn_a", 1: "btn_b", 2: "btn_x", 3: "btn_y",
    4: "btn_lb", 5: "btn_rb", 6: "btn_view", 7: "btn_menu",
    8: "btn_xbox", 9: "btn_l3", 10: "btn_r3",
}

EXCLUDED_VENDORS = {"057e", "054c", "37d7"}
EXCLUDED_KEYWORDS = ("nintendo", "switch", "joy-con", "pro controller", "dualshock", "dualsense", "playstation", "flydigi")
XBOX_VENDORS = {"045e", "1532", "2dc8", "24c6", "0e6f", "0f0d", "3537", "1bad", "0738"}
XBOX_KEYWORDS = ("xbox", "x-box", "xinput", "microsoft")


def read_sysfs(path: str) -> str:
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return ""


def is_xbox_gamepad(js_path: str) -> bool:
    js_name = os.path.basename(js_path)
    base = f"/sys/class/input/{js_name}/device"
    cap_key = f"{base}/capabilities/key"
    try:
        words = [int(w, 16) for w in read_sysfs(cap_key).split()]
        word_idx = 304 // 64
        bit_idx = 304 % 64
        if len(words) <= word_idx or (words[len(words) - 1 - word_idx] & (1 << bit_idx)) == 0:
            return False
    except ValueError:
        return False

    vendor = read_sysfs(f"{base}/id/vendor").lower()
    name = read_sysfs(f"{base}/name").lower()

    if vendor in EXCLUDED_VENDORS:
        return False
    if any(kw in name for kw in EXCLUDED_KEYWORDS):
        return False

    return vendor in XBOX_VENDORS or any(kw in name for kw in XBOX_KEYWORDS)


def get_device_label(js_path: str) -> str:
    js_name = os.path.basename(js_path)
    raw = read_sysfs(f"/sys/class/input/{js_name}/device/name")
    return raw if raw else js_name


def read_battery(js_path: str):
    js_name = os.path.basename(js_path)
    uniq = read_sysfs(f"/sys/class/input/{js_name}/device/uniq").lower()
    best_cap = -1
    charging = 0

    for ps in sorted(glob.glob("/sys/class/power_supply/*")):
        ps_name = os.path.basename(ps).lower()
        model = read_sysfs(f"{ps}/model_name").lower()
        mfg = read_sysfs(f"{ps}/manufacturer").lower()
        scope = read_sysfs(f"{ps}/scope").lower()

        if scope and scope != "device":
            continue

        matched = False
        if uniq and uniq in ps_name:
            matched = True
        elif any(tag in ps_name or tag in model or tag in mfg for tag in ("xbox", "xone", "gip", "microsoft")):
            matched = True

        if not matched:
            continue

        cap_str = read_sysfs(f"{ps}/capacity")
        if cap_str.isdigit():
            best_cap = max(0, min(100, int(cap_str)))
            status = read_sysfs(f"{ps}/status").lower()
            charging = 1 if status == "charging" else 0
            break

    return best_cap, charging


def find_device(preferred_index: int):
    if preferred_index > 0:
        preferred = f"/dev/input/js{preferred_index}"
        if os.path.exists(preferred):
            return preferred
    for dev in sorted(glob.glob("/dev/input/js*")):
        if is_xbox_gamepad(dev):
            return dev
    return None


def make_state(connected: int, device: str = "", battery: int = -1, charging: int = 0):
    st = {
        "connected": connected,
        "device": device,
        "battery": battery,
        "charging": charging,
        "lx": 0.0, "ly": 0.0,
        "rx": 0.0, "ry": 0.0,
        "lt": 0.0, "rt": 0.0,
        "dx": 0, "dy": 0,
    }
    for k in BTN_MAP.values():
        st.update({k: 0})
    return st


def emit(st):
    sys.stdout.write(json.dumps(st, separators=(",", ":")) + "\n")
    sys.stdout.flush()


def main():
    pref = int(sys.argv.pop(1)) if len(sys.argv) > 1 else 0
    emit(make_state(0))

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

        bat, chg = read_battery(dev)
        st = make_state(1, get_device_label(dev), bat, chg)
        raw_pressed = {k: False for k in BTN_MAP.values()}
        hold_until = {k: 0.0 for k in BTN_MAP.values()}
        last_bat_check = time.time()
        emit(st)

        try:
            while True:
                has_hold = any(t > 0.0 for t in hold_until.values())
                timeout = 0.05 if has_hold else 0.5
                r, _, _ = select.select([fd], [], [], timeout)
                now = time.time()
                if not os.path.exists(dev):
                    break

                dirty = False
                if now - last_bat_check >= 15.0:
                    last_bat_check = now
                    nbat, nchg = read_battery(dev)
                    if st.get("battery") != nbat or st.get("charging") != nchg:
                        st.update({"battery": nbat, "charging": nchg})
                        dirty = True

                for k in BTN_MAP.values():
                    if hold_until.get(k, 0.0) > 0.0 and now >= hold_until.get(k, 0.0):
                        hold_until.update({k: 0.0})
                    want = 1 if (raw_pressed.get(k, False) or (now < hold_until.get(k, 0.0))) else 0
                    if st.get(k) != want:
                        st.update({k: want})
                        dirty = True

                if r:
                    data = os.read(fd, EVENT_SIZE)
                    if len(data) < EVENT_SIZE:
                        break
                    _, val, etype, num = struct.unpack(EVENT_FORMAT, data)
                    is_init = (etype & 0x80) != 0
                    kind = etype & ~0x80

                    if kind == 1 and not is_init:
                        bname = BTN_MAP.get(num)
                        if bname is not None:
                            pressed = val != 0
                            raw_pressed.update({bname: pressed})
                            if pressed:
                                hold_until.update({bname: now + MIN_HOLD})
                                if st.get(bname) != 1:
                                    st.update({bname: 1})
                                    dirty = True
                            else:
                                want = 1 if now < hold_until.get(bname, 0.0) else 0
                                if st.get(bname) != want:
                                    st.update({bname: want})
                                    dirty = True
                    elif kind == 2 and not is_init:
                        if num in (0, 1, 3, 4) and abs(val) < 5500:
                            val = 0
                        if num == 0:
                            nv = round(max(-1.0, min(1.0, val / 32767.0)), 2)
                            if st.get("lx") != nv: st.update({"lx": nv}); dirty = True
                        elif num == 1:
                            nv = round(max(-1.0, min(1.0, val / 32767.0)), 2)
                            if st.get("ly") != nv: st.update({"ly": nv}); dirty = True
                        elif num == 2:
                            nv = round(max(0.0, min(1.0, (val + 32767) / 65534.0)), 2)
                            if st.get("lt") != nv: st.update({"lt": nv}); dirty = True
                        elif num == 3:
                            nv = round(max(-1.0, min(1.0, val / 32767.0)), 2)
                            if st.get("rx") != nv: st.update({"rx": nv}); dirty = True
                        elif num == 4:
                            nv = round(max(-1.0, min(1.0, val / 32767.0)), 2)
                            if st.get("ry") != nv: st.update({"ry": nv}); dirty = True
                        elif num == 5:
                            nv = round(max(0.0, min(1.0, (val + 32767) / 65534.0)), 2)
                            if st.get("rt") != nv: st.update({"rt": nv}); dirty = True
                        elif num == 6:
                            nv = -1 if val < -16000 else (1 if val > 16000 else 0)
                            if st.get("dx") != nv: st.update({"dx": nv}); dirty = True
                        elif num == 7:
                            nv = -1 if val < -16000 else (1 if val > 16000 else 0)
                            if st.get("dy") != nv: st.update({"dy": nv}); dirty = True

                if dirty:
                    emit(st)
        except OSError:
            pass
        finally:
            try:
                os.close(fd)
            except OSError:
                pass
            emit(make_state(0))
            time.sleep(0.5)


if __name__ == "__main__":
    main()
