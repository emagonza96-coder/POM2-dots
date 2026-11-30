#!/usr/bin/env python3
import os
import sys
import time
import struct
import fcntl
import subprocess
import argparse

UI_SET_EVBIT = 0x40045564
UI_SET_KEYBIT = 0x40045565
UI_DEV_SETUP = 0x405c5503
UI_DEV_CREATE = 0x5501
UI_DEV_DESTROY = 0x5502

EV_SYN = 0x00
EV_KEY = 0x01
SYN_REPORT = 0

KEY_ESC = 1
KEY_1 = 2
KEY_2 = 3
KEY_3 = 4
KEY_4 = 5
KEY_5 = 6
KEY_6 = 7
KEY_7 = 8
KEY_8 = 9
KEY_9 = 10
KEY_0 = 11
KEY_ENTER = 28
KEY_TAB = 15
KEY_SPACE = 57

KEY_MAP = {
    "1": KEY_1, "2": KEY_2, "3": KEY_3, "4": KEY_4, "5": KEY_5,
    "6": KEY_6, "7": KEY_7, "8": KEY_8, "9": KEY_9, "0": KEY_0,
    "enter": KEY_ENTER, "return": KEY_ENTER, "esc": KEY_ESC, "escape": KEY_ESC,
    "tab": KEY_TAB, "space": KEY_SPACE
}

def emit_event(fd, ev_type, code, value):
    now = time.time()
    tv_sec = int(now)
    tv_usec = int((now - tv_sec) * 1000000)
    # struct input_event { struct timeval time; __u16 type; __u16 code; __s32 value; }
    data = struct.pack("@llHHi", tv_sec, tv_usec, ev_type, code, value)
    os.write(fd, data)

def press_key(fd, code):
    emit_event(fd, EV_KEY, code, 1)
    emit_event(fd, EV_SYN, SYN_REPORT, 0)
    time.sleep(0.04)
    emit_event(fd, EV_KEY, code, 0)
    emit_event(fd, EV_SYN, SYN_REPORT, 0)
    time.sleep(0.04)

def log(msg):
    if os.environ.get("POM2_DEBUG") != "1":
        return
    try:
        with open("/tmp/pom2-sendkey.log", "a") as f:
            f.write(f"{time.strftime('%X')} {msg}\n")
    except Exception:
        pass

def get_hypr_env():
    env = os.environ.copy()
    if env.get("HYPRLAND_INSTANCE_SIGNATURE"):
        log(f"get_hypr_env: using existing HYPRLAND_INSTANCE_SIGNATURE={env['HYPRLAND_INSTANCE_SIGNATURE']}")
        return env

    user_id = os.getuid()
    hypr_base = f"/run/user/{user_id}/hypr"
    log(f"get_hypr_env: hypr_base={hypr_base} exists={os.path.exists(hypr_base)}")
    if os.path.exists(hypr_base):
        try:
            entries = os.listdir(hypr_base)
            log(f"get_hypr_env entries in {hypr_base}: {entries}")
            entries = [d for d in entries if os.path.isdir(os.path.join(hypr_base, d))]
            entries.sort(key=lambda d: os.path.getmtime(os.path.join(hypr_base, d)), reverse=True)
            for ent in entries:
                sock = os.path.join(hypr_base, ent, ".socket.sock")
                sock_exists = os.path.exists(sock)
                log(f"checking {sock}: exists={sock_exists}")
                if sock_exists:
                    env["HYPRLAND_INSTANCE_SIGNATURE"] = ent
                    log(f"selected HYPRLAND_INSTANCE_SIGNATURE={ent}")
                    break
        except Exception as e:
            log(f"get_hypr_env error: {e}")
    else:
        # Check /tmp/hypr
        tmp_hypr = f"/tmp/hypr"
        log(f"checking tmp_hypr={tmp_hypr} exists={os.path.exists(tmp_hypr)}")
        if os.path.exists(tmp_hypr):
            try:
                entries = os.listdir(tmp_hypr)
                log(f"tmp_hypr entries: {entries}")
                for ent in entries:
                    sock = os.path.join(tmp_hypr, ent, ".socket.sock")
                    if os.path.exists(sock):
                        env["HYPRLAND_INSTANCE_SIGNATURE"] = ent
                        log(f"selected from tmp HYPRLAND_INSTANCE_SIGNATURE={ent}")
                        break
            except Exception as e:
                log(f"tmp_hypr error: {e}")
    return env

def focus_target_window(surface="ide", pid=None):
    env = get_hypr_env()
    try:
        if surface == "cli":
            if pid:
                res = subprocess.run(
                    ["hyprctl", "dispatch", "focuswindow", f"pid:{pid}"],
                    capture_output=True, text=True, timeout=1, env=env
                )
                log(f"focuswindow pid:{pid}: returncode={res.returncode}")
                if res.returncode == 0 and "ok" in res.stdout.lower():
                    return
            res = subprocess.run(
                ["hyprctl", "dispatch", "focuswindow", "class:^(kitty)$"],
                capture_output=True, text=True, timeout=1, env=env
            )
            log(f"focuswindow class:^(kitty)$: returncode={res.returncode} stdout={res.stdout.strip()}")
        else:
            res = subprocess.run(
                ["hyprctl", "dispatch", "focuswindow", "class:^(antigravity-ide)$"],
                capture_output=True, text=True, timeout=1, env=env
            )
            log(f"focuswindow class:^(antigravity-ide)$: returncode={res.returncode} stdout={res.stdout.strip()}")
            if res.returncode != 0 or "ok" not in res.stdout.lower():
                res2 = subprocess.run(
                    ["hyprctl", "dispatch", "focuswindow", "class:^(antigravity.*)$"],
                    capture_output=True, text=True, timeout=1, env=env
                )
                log(f"focuswindow fallback class:^(antigravity.*)$: returncode={res2.returncode} stdout={res2.stdout.strip()}")
    except Exception as e:
        log(f"focuswindow failed: {e}")

def main():
    parser = argparse.ArgumentParser(description="POM-2 Virtual Keyboard Input Dispatcher")
    parser.add_argument("--surface", choices=["ide", "cli"], default="ide", help="Target surface (ide or cli)")
    parser.add_argument("--pid", type=int, default=None, help="Process PID of target window")
    parser.add_argument("--option", type=int, help="Select numbered option (1-9) then submit")
    parser.add_argument("--key", type=str, help="Key to press (e.g., enter, 1, esc)")
    parser.add_argument("--clipboard", type=str, help="Text to copy to clipboard via wl-copy")
    parser.add_argument("--focus-only", action="store_true", help="Only focus target window")
    args = parser.parse_args()

    log(f"invoked with surface={args.surface} pid={args.pid} option={args.option} key={args.key} clipboard={bool(args.clipboard)} focus_only={args.focus_only}")

    if args.clipboard:
        try:
            subprocess.run(["wl-copy", args.clipboard], capture_output=True, timeout=1)
        except Exception:
            pass

    # 1. Focus target window (Kitty for CLI, Antigravity for IDE)
    focus_target_window(surface=args.surface, pid=args.pid)

    if args.focus_only:
        return

    # Wait for window focus switch
    time.sleep(0.12)

    # 2. Open /dev/uinput and create virtual keyboard
    try:
        fd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
    except Exception as e:
        sys.stderr.write(f"Cannot open /dev/uinput: {e}\n")
        return

    try:
        fcntl.ioctl(fd, UI_SET_EVBIT, EV_KEY)
        for code in set(KEY_MAP.values()):
            fcntl.ioctl(fd, UI_SET_KEYBIT, code)

        name = b"POM2-Virtual-Input"
        setup = struct.pack("<HHHH80sI", 0x03, 0x1234, 0x5678, 0x01, name.ljust(80, b"\0"), 0)
        fcntl.ioctl(fd, UI_DEV_SETUP, setup)
        fcntl.ioctl(fd, UI_DEV_CREATE)

        # Allow kernel device registration
        time.sleep(0.08)

        if args.option and 1 <= args.option <= 9:
            k = KEY_MAP[str(args.option)]
            log(f"Emitting key code {k} for option {args.option}")
            press_key(fd, k)
            time.sleep(0.08)
            log("Emitting KEY_ENTER")
            press_key(fd, KEY_ENTER)
        elif args.key:
            k_name = args.key.lower()
            if k_name in KEY_MAP:
                log(f"Emitting key {k_name}")
                press_key(fd, KEY_MAP[k_name])

        time.sleep(0.04)
        fcntl.ioctl(fd, UI_DEV_DESTROY)
        log("Destroyed virtual device cleanly")
    finally:
        os.close(fd)

if __name__ == "__main__":
    main()
