#!/usr/bin/env python3
import fcntl
import glob
import json
import os
import select
import struct
import subprocess
import sys
import time

EVENT_FORMAT = "IhBB"
EVENT_SIZE = struct.calcsize(EVENT_FORMAT)
EV_FORMAT = "llHHi"
EV_SIZE = struct.calcsize(EV_FORMAT)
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
STEAM_EXTRA_KEYS = (
    "btn_qam", "btn_l4", "btn_r4", "btn_l5", "btn_r5",
    "lpad_touch", "lpad_click", "rpad_touch", "rpad_click",
)

NINTENDO_VENDORS = {"057e"}
NINTENDO_KEYWORDS = ("nintendo", "pro controller", "joy-con", "switch")

SONY_VENDORS = {"054c"}
SONY_KEYWORDS = ("dualsense", "dualshock", "playstation", "wireless controller")

FLYDIGI_VENDORS = {"37d7"}
FLYDIGI_KEYWORDS = ("flydigi", "apex")

STEAM_VENDORS = {"28de"}
STEAM_KEYWORDS = ("steam controller", "valve")

XBOX_VENDORS = {"045e", "1532", "2dc8", "24c6", "0e6f", "0f0d", "3537", "1bad", "0738"}
XBOX_KEYWORDS = ("xbox", "x-box", "xinput", "microsoft", "gamepad", "controller", "8bitdo", "gamesir", "gulikit")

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
    elif vendor in SONY_VENDORS or any(kw in name for kw in SONY_KEYWORDS):
        ctrl_type = "dualsense"
    elif vendor in FLYDIGI_VENDORS or any(kw in name for kw in FLYDIGI_KEYWORDS):
        ctrl_type = "apex"
    elif vendor in STEAM_VENDORS or any(kw in name for kw in STEAM_KEYWORDS):
        ctrl_type = "steam"
    elif vendor in XBOX_VENDORS or any(kw in name for kw in XBOX_KEYWORDS):
        ctrl_type = "xbox"
    else:
        return None

    return {
        "path": js_path,
        "hidraw": None,
        "name": raw_name if raw_name else js_name,
        "vendor": vendor,
        "product": product,
        "type": ctrl_type,
    }

def find_steam_hidraw_path():
    for hr in sorted(glob.glob("/dev/hidraw*")):
        hr_name = os.path.basename(hr)
        uevent = read_sysfs(f"/sys/class/hidraw/{hr_name}/device/uevent").lower()
        if "28de" not in uevent:
            continue
        if any(p in uevent for p in ("1302", "1303", "1304", "1305", "1102", "1142")):
            return hr
    return None

def find_event_node_for_js(js_name: str):
    if not js_name or not js_name.startswith("js"):
        return None
    dev_dir = f"/sys/class/input/{js_name}/device"
    if not os.path.isdir(dev_dir):
        return None
    for entry in sorted(os.listdir(dev_dir)):
        if entry.startswith("event"):
            ev_path = f"/dev/input/{entry}"
            if os.path.exists(ev_path):
                return ev_path
    return None

def buzz_device(ctrl_type: str, js_name: str) -> int:
    if ctrl_type == "steam":
        hr = f"/dev/{js_name}" if js_name.startswith("hidraw") and os.path.exists(f"/dev/{js_name}") else find_steam_hidraw_path()
        if hr:
            try:
                fd = os.open(hr, os.O_WRONLY)
                rumble = struct.Struct("<BBHHbHb")
                for speed, secs in ((35000, 0.08), (60000, 0.28), (30000, 0.10)):
                    end = time.time() + secs
                    while time.time() < end:
                        os.write(fd, rumble.pack(0x80, 0, 0, speed, 0, speed, 0))
                        time.sleep(0.04)
                os.write(fd, rumble.pack(0x80, 0, 0, 0, 0, 0, 0))
                os.close(fd)
                return 0
            except OSError:
                pass

    ev_path = find_event_node_for_js(js_name)
    if not ev_path:
        return 1
    try:
        fd = os.open(ev_path, os.O_RDWR)
    except OSError:
        return 1

    try:
        EVIOCSFF = 0x40304580
        EVIOCRMFF = 0x40044581
        effect = bytearray(48)
        struct.pack_into("<HhHHHHHH", effect, 0, 0x50, -1, 0, 0, 0, 350, 0, 0xC000)
        struct.pack_into("<H", effect, 16, 0x8000)
        res = fcntl.ioctl(fd, EVIOCSFF, bytes(effect))
        eff_id = struct.unpack_from("<h", res, 2)[0]
        os.write(fd, struct.pack(EV_FORMAT, 0, 0, 0x15, eff_id, 1))
        time.sleep(0.36)
        os.write(fd, struct.pack(EV_FORMAT, 0, 0, 0x15, eff_id, 0))
        fcntl.ioctl(fd, EVIOCRMFF, eff_id)
        return 0
    except OSError:
        return 1
    finally:
        try:
            os.close(fd)
        except OSError:
            pass

def open_dualsense_touchpad(js_path: str = ""):
    target_uniq = ""
    if js_path:
        js_name = os.path.basename(js_path)
        target_uniq = read_sysfs(f"/sys/class/input/{js_name}/device/uniq").lower()

    fallback_ev = None
    for ev in sorted(glob.glob("/dev/input/event*")):
        ev_name = os.path.basename(ev)
        name = read_sysfs(f"/sys/class/input/{ev_name}/device/name").lower()
        vendor = read_sysfs(f"/sys/class/input/{ev_name}/device/id/vendor").lower()
        if vendor == "054c" and "touchpad" in name:
            ev_uniq = read_sysfs(f"/sys/class/input/{ev_name}/device/uniq").lower()
            if target_uniq and ev_uniq == target_uniq:
                try:
                    return os.open(ev, os.O_RDONLY | os.O_NONBLOCK)
                except OSError:
                    continue
            elif fallback_ev is None:
                fallback_ev = ev

    if fallback_ev and not target_uniq:
        try:
            return os.open(fallback_ev, os.O_RDONLY | os.O_NONBLOCK)
        except OSError:
            return None
    return None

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
    if len(payload) < 16 or payload[0:2] != b"\x5a\xa5" or payload[2] != 0x02:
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

def parse_steam_hid(buf: bytes):
    if len(buf) < 3:
        return None
    rid = buf[0]
    if rid in (0x03, 0x43):
        if rid == 0x43 and buf[1] in (1, 2) and buf[2] <= 100:
            return {"battery": int(buf[2]), "charging": 1 if buf[1] == 2 else 0}
        if rid == 0x03 and buf[2] <= 100:
            return {"battery": int(buf[2]), "charging": 1 if buf[1] == 1 else 0}
        return None

    if rid == 0x01 and len(buf) >= 30:
        buttons = struct.unpack_from("<I", buf, 2)[0]
        lt_raw, rt_raw, lx_raw, ly_raw, rx_raw, ry_raw, lpx, lpy, _, rpx, rpy = struct.unpack_from("<hhhhhhhhHhh", buf, 6)
    elif rid in (0x04, 0x05) and len(buf) >= 32:
        buttons = struct.unpack_from("<I", buf, 2)[0]
        lt_raw, rt_raw, lx_raw, ly_raw, rx_raw, ry_raw, _, lpx, lpy, _, rpx, rpy = struct.unpack_from("<hhhhhhHhhHhh", buf, 6)
    elif rid in (0x42, 0x45, 0x47) and len(buf) >= 46:
        payload = buf[1:]
        _, buttons, lt_raw, rt_raw, lx_raw, ly_raw, rx_raw, ry_raw = struct.unpack_from("<BIhhhhhh", payload, 0)
        pad_offset = 19 if rid == 0x47 else 17
        lpx, lpy, _, rpx, rpy, _ = struct.unpack_from("<hhHhhH", payload, pad_offset)
        return {
            "btn_south": 1 if (buttons & (1 << 0)) else 0,
            "btn_east": 1 if (buttons & (1 << 1)) else 0,
            "btn_west": 1 if (buttons & (1 << 2)) else 0,
            "btn_north": 1 if (buttons & (1 << 3)) else 0,
            "btn_qam": 1 if (buttons & (1 << 4)) else 0,
            "btn_r3": 1 if (buttons & (1 << 5)) else 0,
            "btn_select": 1 if (buttons & (1 << 6)) else 0,
            "btn_r4": 1 if (buttons & (1 << 7)) else 0,
            "btn_r5": 1 if (buttons & (1 << 8)) else 0,
            "btn_r": 1 if (buttons & (1 << 9)) else 0,
            "dy": -1 if (buttons & (1 << 13)) else (1 if (buttons & (1 << 10)) else 0),
            "dx": -1 if (buttons & (1 << 12)) else (1 if (buttons & (1 << 11)) else 0),
            "btn_start": 1 if (buttons & (1 << 14)) else 0,
            "btn_l3": 1 if (buttons & (1 << 15)) else 0,
            "btn_home": 1 if (buttons & (1 << 16)) else 0,
            "btn_l4": 1 if (buttons & (1 << 17)) else 0,
            "btn_l5": 1 if (buttons & (1 << 18)) else 0,
            "btn_l": 1 if (buttons & (1 << 19)) else 0,
            "rpad_touch": 1 if (buttons & (1 << 21)) else 0,
            "rpad_click": 1 if (buttons & (1 << 22)) else 0,
            "lpad_touch": 1 if (buttons & (1 << 25)) else 0,
            "lpad_click": 1 if (buttons & (1 << 26)) else 0,
            "lt": round(max(0.0, min(1.0, lt_raw / 32767.0)), 2),
            "rt": round(max(0.0, min(1.0, rt_raw / 32767.0)), 2),
            "lx": round(max(-1.0, min(1.0, lx_raw / 32767.0)), 2),
            "ly": round(max(-1.0, min(1.0, -ly_raw / 32767.0)), 2),
            "rx": round(max(-1.0, min(1.0, rx_raw / 32767.0)), 2),
            "ry": round(max(-1.0, min(1.0, -ry_raw / 32767.0)), 2),
            "lpad_x": round(max(-1.0, min(1.0, lpx / 32768.0)), 2),
            "lpad_y": round(max(-1.0, min(1.0, -lpy / 32768.0)), 2),
            "rpad_x": round(max(-1.0, min(1.0, rpx / 32768.0)), 2),
            "rpad_y": round(max(-1.0, min(1.0, -rpy / 32768.0)), 2),
        }
    else:
        return None

    def bit(n):
        return 1 if (buttons & (1 << n)) else 0

    return {
        "btn_south": bit(0),
        "btn_east": bit(1),
        "btn_west": bit(2),
        "btn_north": bit(3),
        "btn_l": bit(5),
        "btn_r": bit(6),
        "btn_select": bit(14),
        "btn_start": bit(15),
        "btn_home": bit(19),
        "btn_qam": bit(23),
        "btn_l3": bit(27),
        "btn_r3": bit(28),
        "btn_l4": bit(16),
        "btn_r4": bit(17),
        "btn_l5": bit(18),
        "btn_r5": bit(20),
        "lpad_touch": bit(25),
        "lpad_click": bit(26),
        "rpad_touch": bit(21),
        "rpad_click": bit(22),
        "dy": -1 if bit(13) else (1 if bit(11) else 0),
        "dx": -1 if bit(10) else (1 if bit(12) else 0),
        "lt": round(max(0.0, min(1.0, lt_raw / 32767.0)), 2),
        "rt": round(max(0.0, min(1.0, rt_raw / 32767.0)), 2),
        "lx": round(max(-1.0, min(1.0, lx_raw / 32767.0)), 2),
        "ly": round(max(-1.0, min(1.0, -ly_raw / 32767.0)), 2),
        "rx": round(max(-1.0, min(1.0, rx_raw / 32767.0)), 2),
        "ry": round(max(-1.0, min(1.0, -ry_raw / 32767.0)), 2),
        "lpad_x": round(max(-1.0, min(1.0, lpx / 32768.0)), 2),
        "lpad_y": round(max(-1.0, min(1.0, -lpy / 32768.0)), 2),
        "rpad_x": round(max(-1.0, min(1.0, rpx / 32768.0)), 2),
        "rpad_y": round(max(-1.0, min(1.0, -rpy / 32768.0)), 2),
    }

def try_lock_name(lock_name: str):
    os.makedirs(LOCK_DIR, exist_ok=True)
    lock_path = os.path.join(LOCK_DIR, f"{lock_name}.lock")
    lock_fd = None
    try:
        lock_fd = os.open(lock_path, os.O_CREAT | os.O_RDWR, 0o666)
        fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        os.ftruncate(lock_fd, 0)
        os.write(lock_fd, f"{os.getpid()}\n".encode())
        return lock_fd
    except OSError:
        if lock_fd is not None:
            try:
                os.close(lock_fd)
            except OSError:
                pass
        return None

def release_lock(lock_fd):
    if lock_fd is not None:
        try:
            fcntl.flock(lock_fd, fcntl.LOCK_UN)
            os.close(lock_fd)
        except OSError:
            pass

def bluez_battery(address: str):
    if not address or ":" not in address:
        return None
    dev = "dev_" + address.upper().replace(":", "_")
    for hci in ("hci0", "hci1", "hci2"):
        try:
            out = subprocess.run(
                [
                    "busctl", "--system", "get-property", "org.bluez",
                    f"/org/bluez/{hci}/{dev}", "org.bluez.Battery1", "Percentage",
                ],
                capture_output=True, text=True, timeout=2,
            ).stdout.split()
        except (OSError, subprocess.TimeoutExpired):
            return None
        if len(out) == 2 and out[0] == "y":
            try:
                return max(0, min(100, int(out[1])))
            except ValueError:
                return None
    return None

def read_battery(js_path: str, ctrl_type: str):
    if not js_path:
        return -1, 0
    js_name = os.path.basename(js_path)
    uniq = read_sysfs(f"/sys/class/input/{js_name}/device/uniq").lower()
    best_cap = -1
    charging = 0

    tags = (
        ("nintendo", "switch", "pro controller", "joy-con")
        if ctrl_type == "switch"
        else ("xbox", "xone", "gip", "microsoft", "sony", "dualsense", "ps-controller", "flydigi", "steam")
    )

    for ps in sorted(glob.glob("/sys/class/power_supply/*")):
        ps_name = os.path.basename(ps).lower()
        model = read_sysfs(f"{ps}/model_name").lower()
        mfg = read_sysfs(f"{ps}/manufacturer").lower()
        scope = read_sysfs(f"{ps}/scope").lower()

        if scope and scope != "device":
            continue

        matched = (uniq and uniq in ps_name) or any(tag in ps_name or tag in model or tag in mfg for tag in tags)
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

    if best_cap < 0 and uniq:
        bz = bluez_battery(uniq)
        if bz is not None:
            best_cap = bz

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
        lock_fd = try_lock_name(os.path.basename(dev))
        if lock_fd is not None:
            return info, lock_fd

    if required_type in ("auto", "steam"):
        for hr in sorted(glob.glob("/dev/hidraw*")):
            hr_name = os.path.basename(hr)
            uevent = read_sysfs(f"/sys/class/hidraw/{hr_name}/device/uevent").lower()
            if "28de" not in uevent:
                continue
            if not any(p in uevent for p in ("1302", "1303", "1304", "1305", "1102", "1142")):
                continue
            lock_fd = try_lock_name(hr_name)
            if lock_fd is not None:
                return {
                    "path": None,
                    "hidraw": hr,
                    "name": "Steam Controller",
                    "vendor": "28de",
                    "product": "1302",
                    "type": "steam",
                }, lock_fd

    return None, None

def make_state(connected: int, ctrl_type: str = "xbox", device: str = "", battery: int = -1, charging: int = 0, js_name: str = "", product: str = ""):
    st = {
        "connected": connected,
        "type": ctrl_type,
        "device": device,
        "product": product,
        "js": js_name,
        "battery": battery,
        "charging": charging,
        "idle": 0,
        "lx": 0.0, "ly": 0.0,
        "rx": 0.0, "ry": 0.0,
        "lt": 0.0, "rt": 0.0,
        "dx": 0, "dy": 0,
        "lpad_x": 0.0, "lpad_y": 0.0,
        "rpad_x": 0.0, "rpad_y": 0.0,
    }
    for k in set(XBOX_BTN_MAP.values()) | set(SWITCH_BTN_MAP.values()) | set(APEX_EXTRA_KEYS) | set(STEAM_EXTRA_KEYS):
        st[k] = 0
    return st

def emit(st):
    sys.stdout.write(json.dumps(st, separators=(",", ":")) + "\n")
    sys.stdout.flush()

def main():
    if len(sys.argv) > 1 and sys.argv[1] == "--buzz":
        ctype = sys.argv[2] if len(sys.argv) > 2 else "xbox"
        jname = sys.argv[3] if len(sys.argv) > 3 else ""
        sys.exit(buzz_device(ctype, jname))

    pref = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    deadzone_pct = max(0, min(40, int(sys.argv[2]))) if len(sys.argv) > 2 else 12
    idle_hide_sec = max(0, int(sys.argv[3])) if len(sys.argv) > 3 else 0
    req_type = sys.argv[4] if len(sys.argv) > 4 else "auto"
    deadzone_raw = int(32767 * (deadzone_pct / 100.0))
    deadzone_norm = deadzone_pct / 100.0

    emit(make_state(0))
    while True:
        info, lock_fd = acquire_available_device(pref, req_type)
        if not info:
            time.sleep(0.8)
            continue

        dev = info["path"]
        hr_direct = info["hidraw"]
        node_ref = dev if dev else hr_direct
        js_name = os.path.basename(node_ref)
        ctrl_type = info["type"]
        btn_map = SWITCH_BTN_MAP if ctrl_type == "switch" else XBOX_BTN_MAP
        extra_list = list(APEX_EXTRA_KEYS) if ctrl_type == "apex" else (list(STEAM_EXTRA_KEYS) if ctrl_type == "steam" else [])
        all_keys = list(btn_map.values()) + extra_list

        fd = None
        hid_fd = None

        if dev:
            try:
                fd = os.open(dev, os.O_RDONLY)
            except OSError:
                release_lock(lock_fd)
                time.sleep(0.8)
                continue

        if ctrl_type == "apex":
            hid_fd = open_flydigi_hidraw()
        elif ctrl_type == "steam":
            target_hr = hr_direct or find_steam_hidraw_path()
            if target_hr:
                try:
                    hid_fd = os.open(target_hr, os.O_RDWR | os.O_NONBLOCK)
                    try:
                        fcntl.ioctl(hid_fd, 0xC0414806, bytes([0x01, 0x87, 0x03, 0x30, 0x00, 0x00]) + b"\x00" * 59)
                    except OSError:
                        pass
                except OSError:
                    try:
                        hid_fd = os.open(target_hr, os.O_RDONLY | os.O_NONBLOCK)
                    except OSError:
                        hid_fd = None
        elif ctrl_type == "dualsense":
            hid_fd = open_dualsense_touchpad(dev or "")

        if fd is None and hid_fd is None:
            release_lock(lock_fd)
            time.sleep(0.8)
            continue

        bat, chg = read_battery(dev, ctrl_type)
        st = make_state(1, ctrl_type, info["name"], bat, chg, js_name, info.get("product", ""))
        raw_pressed = {k: False for k in all_keys}
        hold_until = {k: 0.0 for k in all_keys}
        last_bat_check = time.time()
        last_activity = time.time()
        emit(st)

        try:
            while True:
                has_hold = any(t > 0.0 for t in hold_until.values())
                timeout = 0.05 if has_hold else 0.4
                watch_fds = ([fd] if fd is not None else []) + ([hid_fd] if hid_fd is not None else [])
                r, _, _ = select.select(watch_fds, [], [], timeout)
                now = time.time()
                if not os.path.exists(node_ref):
                    break

                dirty = False

                if idle_hide_sec > 0:
                    want_idle = 1 if (now - last_activity) >= idle_hide_sec else 0
                    if st.get("idle") != want_idle:
                        st["idle"] = want_idle
                        dirty = True

                if dev and (now - last_bat_check >= 15.0):
                    last_bat_check = now
                    nbat, nchg = read_battery(dev, ctrl_type)
                    if nbat >= 0 and (st.get("battery") != nbat or st.get("charging") != nchg):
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
                        if ctrl_type == "apex":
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
                        elif ctrl_type == "steam":
                            parsed = parse_steam_hid(pkt)
                            if parsed is not None:
                                if "battery" in parsed:
                                    for k in ("battery", "charging"):
                                        if k in parsed and st.get(k) != parsed[k]:
                                            st[k] = parsed[k]
                                            dirty = True
                                else:
                                    input_changed = False
                                    any_active = False
                                    for k, val in parsed.items():
                                        if k in raw_pressed:
                                            pressed = val != 0
                                            raw_pressed[k] = pressed
                                            if pressed:
                                                any_active = True
                                                hold_until[k] = now + MIN_HOLD
                                                if st.get(k) != 1:
                                                    st[k] = 1
                                                    dirty = True
                                                    input_changed = True
                                        else:
                                            if k in ("lx", "ly", "rx", "ry") and abs(val) < deadzone_norm:
                                                val = 0.0
                                            if k in ("lx", "ly", "rx", "ry", "lt", "rt", "lpad_x", "lpad_y", "rpad_x", "rpad_y"):
                                                if abs(val) > 0.15:
                                                    any_active = True
                                            elif val != 0:
                                                any_active = True
                                            if st.get(k) != val:
                                                st[k] = val
                                                dirty = True
                                                if (isinstance(val, int) and val != 0) or abs(val) > 0.15:
                                                    input_changed = True
                                    if input_changed or any_active:
                                        last_activity = now
                                        if st.get("idle") != 0:
                                            st["idle"] = 0
                                            dirty = True
                        elif ctrl_type == "dualsense":
                            ev_fmt = "llHHi"
                            ev_sz = struct.calcsize(ev_fmt)
                            touch_dirty = False
                            for off in range(0, len(pkt) - ev_sz + 1, ev_sz):
                                _, _, et, ec, ev_val = struct.unpack_from(ev_fmt, pkt, off)
                                if et == 1 and ec == 330:
                                    nv = 1 if ev_val else 0
                                    if st["lpad_touch"] != nv:
                                        st["lpad_touch"] = nv
                                        touch_dirty = True
                                elif et == 1 and ec == 272:
                                    nv = 1 if ev_val else 0
                                    if st["lpad_click"] != nv:
                                        st["lpad_click"] = nv
                                        touch_dirty = True
                                elif et == 3 and ec in (0, 53):
                                    nv = round(max(-1.0, min(1.0, (ev_val / 960.0) - 1.0)), 2)
                                    if st["lpad_x"] != nv:
                                        st["lpad_x"] = nv
                                        touch_dirty = True
                                elif et == 3 and ec in (1, 54):
                                    nv = round(max(-1.0, min(1.0, (ev_val / 540.0) - 1.0)), 2)
                                    if st["lpad_y"] != nv:
                                        st["lpad_y"] = nv
                                        touch_dirty = True
                            if touch_dirty:
                                last_activity = now
                                st["idle"] = 0
                                dirty = True
                    except OSError:
                        try:
                            os.close(hid_fd)
                        except OSError:
                            pass
                        hid_fd = None
                        if fd is None:
                            break
                if fd is not None and fd in r:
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
            if fd is not None:
                try:
                    os.close(fd)
                except OSError:
                    pass
            release_lock(lock_fd)
            emit(make_state(0))
            time.sleep(0.5)

if __name__ == "__main__":
    main()
