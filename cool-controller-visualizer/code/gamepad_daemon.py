#!/usr/bin/env python3
import fcntl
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
LOCK_DIR = "/tmp/noctalia-gamepad-locks"

XBOX_BTN_MAP = {
    0: "btn_south", 1: "btn_east", 2: "btn_west", 3: "btn_north",
    4: "btn_l", 5: "btn_r", 6: "btn_select", 7: "btn_start",
    8: "btn_home", 9: "btn_l3", 10: "btn_r3",
}

SWITCH_BTN_MAP = {
    0: "btn_east", 1: "btn_south", 2: "btn_north", 3: "btn_west",
    4: "btn_misc", 5: "btn_l", 6: "btn_r",
    7: "btn_zl", 8: "btn_zr",
    9: "btn_select", 10: "btn_start", 11: "btn_home",
    12: "btn_l3", 13: "btn_r3",
}

APEX_EXTRA_KEYS = ("btn_lm", "btn_rm", "btn_m1", "btn_m2", "btn_m3", "btn_m4")

NINTENDO_VENDORS = {"057e"}
NINTENDO_KEYWORDS = ("nintendo", "pro controller", "joy-con", "switch")

FLYDIGI_VENDORS = {"37d7"}
FLYDIGI_KEYWORDS = ("flydigi", "apex")

XBOX_VENDORS = {"045e", "1532", "2dc8", "24c6", "0e6f", "0f0d", "3537", "1bad", "0738"}
XBOX_KEYWORDS = ("xbox", "x-box", "xinput", "microsoft", "gamepad", "controller", "8bitdo", "gamesir", "gulikit", "dualsense", "dualshock")

IGNORED_KEYWORDS = (
    "motion sensors", "touchpad", "imu", "gyro", "accelerometer",
    "mouse", "keyboard", "corsair", "logitech g", "razer deathadder",
    "razer viper", "steelseries", "headset", "audio", "consumer control",
)

LEVEL_MAP = {
    "full": 100,
    "high": 85,
    "normal": 65,
    "low": 25,
    "critical": 10,
}


def read_sysfs(path: str) -> str:
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return ""


def get_device_info(js_path: str):
    js_name = os.path.basename(js_path)
    base = f"/sys/class/input/{js_name}/device"
    vendor = read_sysfs(f"{base}/id/vendor").lower()
    product = read_sysfs(f"{base}/id/product").lower()
    raw_name = read_sysfs(f"{base}/name")
    name = raw_name.lower()

    if any(ig in name for ig in IGNORED_KEYWORDS):
        return None

    if vendor in NINTENDO_VENDORS or any(kw in name for kw in NINTENDO_KEYWORDS):
        ctrl_type = "switch"
    elif vendor in FLYDIGI_VENDORS or any(kw in name for kw in FLYDIGI_KEYWORDS):
        ctrl_type = "apex"
    elif vendor in XBOX_VENDORS or any(kw in name for kw in XBOX_KEYWORDS):
        ctrl_type = "xbox"
    else:
        return None

    return {
        "path": js_path,
        "name": raw_name if raw_name else js_name,
        "vendor": vendor,
        "product": product,
        "type": ctrl_type,
    }


def open_flydigi_hidraw():
    for hr in sorted(glob.glob("/dev/hidraw*")):
        hr_name = os.path.basename(hr)
        uevent = read_sysfs(f"/sys/class/hidraw/{hr_name}/device/uevent").lower()
        if "37d7" not in uevent:
            continue
        if "input2" not in uevent and ":02" not in uevent:
            continue
        try:
            fd = os.open(hr, os.O_RDWR | os.O_NONBLOCK)
            cmd = bytearray([0x03, 0x5A, 0xA5, 0x10, 0x07, 0x01, 0x01, 0x00, 0x00, 0x00])
            cmd.append(sum(cmd[3:]) & 0xFF)
            cmd.extend(b"\x00" * (32 - len(cmd)))
            try:
                os.write(fd, bytes(cmd))
            except OSError:
                pass
            return fd
        except OSError:
            continue
    return None


def parse_flydigi_extras(buf: bytes):
    payload = buf
    if len(buf) >= 2 and buf[0] == 0x04 and buf[1:3] == b"\x5a\xa5":
        payload = buf[1:]
    if len(payload) < 16 or payload[0:2] != b"\x5a\xa5":
        return None
    if payload[2] != 0x02:
        return None
    extra = payload[13]
    guide = payload[14]
    return {
        "btn_m1": 1 if (extra & 0x01) else 0,
        "btn_m2": 1 if (extra & 0x02) else 0,
        "btn_m3": 1 if (extra & 0x04) else 0,
        "btn_m4": 1 if (extra & 0x08) else 0,
        "btn_lm": 1 if (extra & 0x10) else 0,
        "btn_rm": 1 if (extra & 0x20) else 0,
        "btn_home": 1 if (guide & 0x01) else 0,
    }


def try_lock_device(js_path: str):
    os.makedirs(LOCK_DIR, exist_ok=True)
    js_name = os.path.basename(js_path)
    lock_path = os.path.join(LOCK_DIR, f"{js_name}.lock")
    try:
        lock_fd = os.open(lock_path, os.O_CREAT | os.O_RDWR, 0o666)
        fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        os.ftruncate(lock_fd, 0)
        os.write(lock_fd, f"{os.getpid()}\n".encode())
        return lock_fd
    except OSError:
        try:
            os.close(lock_fd)
        except Exception:
            pass
        return None


def release_lock(lock_fd):
    if lock_fd is not None:
        try:
            fcntl.flock(lock_fd, fcntl.LOCK_UN)
            os.close(lock_fd)
        except OSError:
            pass


def read_battery(js_path: str, ctrl_type: str):
    js_name = os.path.basename(js_path)
    uniq = read_sysfs(f"/sys/class/input/{js_name}/device/uniq").lower()
    best_cap = -1
    charging = 0

    tags = (
        ("nintendo", "switch", "pro controller", "joy-con")
        if ctrl_type == "switch"
        else ("xbox", "xone", "gip", "microsoft", "sony", "dualsense", "flydigi")
    )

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
        elif any(tag in ps_name or tag in model or tag in mfg for tag in tags):
            matched = True

        if not matched:
            continue

        cap_str = read_sysfs(f"{ps}/capacity")
        if cap_str.isdigit():
            best_cap = max(0, min(100, int(cap_str)))
        else:
            lvl = read_sysfs(f"{ps}/capacity_level").lower()
            if lvl in LEVEL_MAP:
                best_cap = LEVEL_MAP[lvl]

        if best_cap >= 0:
            status = read_sysfs(f"{ps}/status").lower()
            charging = 1 if status == "charging" else 0
            break

    return best_cap, charging


def acquire_available_device(preferred_index: int, required_type: str = "auto"):
    candidates = []
    if preferred_index > 0:
        pref = f"/dev/input/js{preferred_index}"
        if os.path.exists(pref):
            candidates.append(pref)
    for dev in sorted(glob.glob("/dev/input/js*")):
        if dev not in candidates:
            candidates.append(dev)

    for dev in candidates:
        info = get_device_info(dev)
        if not info:
            continue
        if required_type != "auto" and info["type"] != required_type:
            continue
        lock_fd = try_lock_device(dev)
        if lock_fd is not None:
            return info, lock_fd

    return None, None
def make_state(connected: int, ctrl_type: str = "xbox", device: str = "", battery: int = -1, charging: int = 0, js_name: str = ""):
    st = {
        "connected": connected,
        "type": ctrl_type,
        "device": device,
        "js": js_name,
        "battery": battery,
        "charging": charging,
        "idle": 0,
        "lx": 0.0, "ly": 0.0,
        "rx": 0.0, "ry": 0.0,
        "lt": 0.0, "rt": 0.0,
        "dx": 0, "dy": 0,
    }
    for k in set(XBOX_BTN_MAP.values()) | set(SWITCH_BTN_MAP.values()) | set(APEX_EXTRA_KEYS):
        st[k] = 0
    return st


def emit(st):
    sys.stdout.write(json.dumps(st, separators=(",", ":")) + "\n")
    sys.stdout.flush()


def main():
    pref = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    deadzone_pct = max(0, min(40, int(sys.argv[2]))) if len(sys.argv) > 2 else 12
    idle_hide_sec = max(0, int(sys.argv[3])) if len(sys.argv) > 3 else 0
    req_type = sys.argv[4] if len(sys.argv) > 4 else "auto"
    deadzone_raw = int(32767 * (deadzone_pct / 100.0))

    emit(make_state(0))

    while True:
        info, lock_fd = acquire_available_device(pref, req_type)
        if not info:
            time.sleep(0.8)
            continue

        dev = info["path"]
        js_name = os.path.basename(dev)
        ctrl_type = info["type"]
        btn_map = SWITCH_BTN_MAP if ctrl_type == "switch" else XBOX_BTN_MAP
        all_keys = list(btn_map.values()) + (list(APEX_EXTRA_KEYS) if ctrl_type == "apex" else [])

        try:
            fd = os.open(dev, os.O_RDONLY)
        except OSError:
            release_lock(lock_fd)
            time.sleep(0.8)
            continue

        hid_fd = open_flydigi_hidraw() if ctrl_type == "apex" else None

        bat, chg = read_battery(dev, ctrl_type)
        st = make_state(1, ctrl_type, info["name"], bat, chg, js_name)
        raw_pressed = {k: False for k in all_keys}
        hold_until = {k: 0.0 for k in all_keys}
        last_bat_check = time.time()
        last_activity = time.time()
        emit(st)

        try:
            while True:
                has_hold = any(t > 0.0 for t in hold_until.values())
                timeout = 0.05 if has_hold else 0.4
                watch_fds = [fd] + ([hid_fd] if hid_fd is not None else [])
                r, _, _ = select.select(watch_fds, [], [], timeout)
                now = time.time()
                if not os.path.exists(dev):
                    break

                dirty = False

                if idle_hide_sec > 0:
                    want_idle = 1 if (now - last_activity) >= idle_hide_sec else 0
                    if st.get("idle") != want_idle:
                        st["idle"] = want_idle
                        dirty = True

                if now - last_bat_check >= 15.0:
                    last_bat_check = now
                    nbat, nchg = read_battery(dev, ctrl_type)
                    if st.get("battery") != nbat or st.get("charging") != nchg:
                        st["battery"] = nbat
                        st["charging"] = nchg
                        dirty = True

                for k in all_keys:
                    if hold_until.get(k, 0.0) > 0.0 and now >= hold_until.get(k, 0.0):
                        hold_until[k] = 0.0
                    want = 1 if (raw_pressed.get(k, False) or (now < hold_until.get(k, 0.0))) else 0
                    if st.get(k) != want:
                        st[k] = want
                        dirty = True

                if hid_fd is not None and hid_fd in r:
                    try:
                        pkt = os.read(hid_fd, 64)
                        extras = parse_flydigi_extras(pkt)
                        if extras is not None:
                            for k, pressed_int in extras.items():
                                if k == "btn_home" and pressed_int == 0:
                                    continue
                                pressed = pressed_int != 0
                                raw_pressed[k] = pressed
                                if pressed:
                                    last_activity = now
                                    st["idle"] = 0
                                    hold_until[k] = now + MIN_HOLD
                                    if st.get(k) != 1:
                                        st[k] = 1
                                        dirty = True
                    except OSError:
                        try:
                            os.close(hid_fd)
                        except OSError:
                            pass
                        hid_fd = None

                if fd in r:
                    data = os.read(fd, EVENT_SIZE)
                    if len(data) < EVENT_SIZE:
                        break
                    _, val, etype, num = struct.unpack(EVENT_FORMAT, data)
                    is_init = (etype & 0x80) != 0
                    kind = etype & ~0x80

                    if not is_init:
                        last_activity = now
                        if st.get("idle") != 0:
                            st["idle"] = 0
                            dirty = True

                    if kind == 1 and not is_init:
                        bname = btn_map.get(num)
                        if bname is not None:
                            pressed = val != 0
                            raw_pressed[bname] = pressed
                            if pressed:
                                hold_until[bname] = now + MIN_HOLD
                                if st.get(bname) != 1:
                                    st[bname] = 1
                                    dirty = True
                            else:
                                want = 1 if now < hold_until.get(bname, 0.0) else 0
                                if st.get(bname) != want:
                                    st[bname] = want
                                    dirty = True

                    elif kind == 2 and not is_init:
                        if ctrl_type == "switch":
                            if num in (0, 1, 2, 3) and abs(val) < deadzone_raw:
                                val = 0
                            if num == 0:
                                nv = round(max(-1.0, min(1.0, val / 32767.0)), 2)
                                if st["lx"] != nv: st["lx"] = nv; dirty = True
                            elif num == 1:
                                nv = round(max(-1.0, min(1.0, val / 32767.0)), 2)
                                if st["ly"] != nv: st["ly"] = nv; dirty = True
                            elif num == 2:
                                nv = round(max(-1.0, min(1.0, val / 32767.0)), 2)
                                if st["rx"] != nv: st["rx"] = nv; dirty = True
                            elif num == 3:
                                nv = round(max(-1.0, min(1.0, val / 32767.0)), 2)
                                if st["ry"] != nv: st["ry"] = nv; dirty = True
                            elif num in (4, 6):
                                nv = -1 if val < -16000 else (1 if val > 16000 else 0)
                                if st["dx"] != nv: st["dx"] = nv; dirty = True
                            elif num in (5, 7):
                                nv = -1 if val < -16000 else (1 if val > 16000 else 0)
                                if st["dy"] != nv: st["dy"] = nv; dirty = True
                        else:
                            if num in (0, 1, 3, 4) and abs(val) < deadzone_raw:
                                val = 0
                            if num == 0:
                                nv = round(max(-1.0, min(1.0, val / 32767.0)), 2)
                                if st["lx"] != nv: st["lx"] = nv; dirty = True
                            elif num == 1:
                                nv = round(max(-1.0, min(1.0, val / 32767.0)), 2)
                                if st["ly"] != nv: st["ly"] = nv; dirty = True
                            elif num == 2:
                                nv = round(max(0.0, min(1.0, (val + 32767) / 65534.0)), 2)
                                if st["lt"] != nv: st["lt"] = nv; dirty = True
                            elif num == 3:
                                nv = round(max(-1.0, min(1.0, val / 32767.0)), 2)
                                if st["rx"] != nv: st["rx"] = nv; dirty = True
                            elif num == 4:
                                nv = round(max(-1.0, min(1.0, val / 32767.0)), 2)
                                if st["ry"] != nv: st["ry"] = nv; dirty = True
                            elif num == 5:
                                nv = round(max(0.0, min(1.0, (val + 32767) / 65534.0)), 2)
                                if st["rt"] != nv: st["rt"] = nv; dirty = True
                            elif num == 6:
                                nv = -1 if val < -16000 else (1 if val > 16000 else 0)
                                if st["dx"] != nv: st["dx"] = nv; dirty = True
                            elif num == 7:
                                nv = -1 if val < -16000 else (1 if val > 16000 else 0)
                                if st["dy"] != nv: st["dy"] = nv; dirty = True

                if dirty:
                    emit(st)
        except OSError:
            pass
        finally:
            if hid_fd is not None:
                try:
                    os.close(hid_fd)
                except OSError:
                    pass
            try:
                os.close(fd)
            except OSError:
                pass
            release_lock(lock_fd)
            emit(make_state(0))
            time.sleep(0.5)


if __name__ == "__main__":
    main()
