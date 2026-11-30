#!/usr/bin/env python3
import sys
import json
import subprocess
import re
import os
import signal

def run_cmd(cmd):
    try:
        res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, check=True)
        return res.stdout.strip()
    except Exception:
        return ""

def get_sink_icon(name, desc, form_factor="", bus=""):
    text = f"{name} {desc} {form_factor} {bus}".lower()
    if "bluez" in text or "bluetooth" in text:
        if "head" in text or "auricular" in text or "ear" in text:
            return "󰋋"
        return "󰂯"
    if "headphone" in text or "headset" in text or "auricular" in text or "audifono" in text:
        return "󰋋"
    if "hdmi" in text or "displayport" in text or "monitor" in text or "tv" in text:
        return "󰍹"
    if "speaker" in text or "bocina" in text or "altavoz" in text or "internal" in text or "acp" in text:
        return "󰓃"
    return "󰕾"

def get_app_icon(app_name, binary_name=""):
    text = f"{app_name} {binary_name}".lower()
    if "firefox" in text:
        return "󰈹"
    if "spotify" in text:
        return "󰓇"
    if "chrome" in text or "chromium" in text or "brave" in text:
        return "󰊯"
    if "discord" in text or "webcord" in text or "vesktop" in text:
        return "󰙯"
    if "telegram" in text:
        return "󰒥"
    if "mpv" in text or "vlc" in text or "video" in text:
        return "󰕼"
    if "steam" in text or "game" in text:
        return "󰊴"
    return "󰎆"

def clean_device_name(name, desc):
    if desc and desc != "(null)" and desc != "Audio Coprocessor":
        return desc
    if "Speakers" in desc or "Speakers" in name:
        return "Altavoces de Laptop"
    if "Speaker" in desc or "Speaker" in name:
        return "Altavoces"
    if "bluez" in name:
        parts = desc.split()
        return desc if desc else "Bluetooth Audio"
    if desc and desc != "(null)":
        return desc
    return name.split(".")[-1]

def get_volume_icon(vol, muted):
    if muted or vol <= 0.001:
        return "󰖁"
    if vol < 0.33:
        return "󰕿"
    if vol < 0.67:
        return "󰖀"
    return "󰕾"

def get_status():
    default_sink_name = run_cmd(["pactl", "get-default-sink"])
    
    # Obtener Sinks
    sinks_raw = run_cmd(["pactl", "-f", "json", "list", "sinks"])
    sinks_data = []
    try:
        if sinks_raw:
            sinks_data = json.loads(sinks_raw)
    except Exception:
        sinks_data = []

    sinks_map = {}
    parsed_sinks = []
    
    master_level = 0.5
    master_muted = False
    master_state = "SUSPENDED"
    
    for s in sinks_data:
        s_id = s.get("index")
        s_name = s.get("name", "")
        props = s.get("properties", {})
        desc = props.get("device.description", s.get("description", ""))
        nick = props.get("node.nick", "")
        display_name = nick if nick and nick != "Loopback PCM" else (desc if desc else s_name)
        display_name = clean_device_name(s_name, display_name)
        
        form_factor = props.get("device.form_factor", "")
        bus = props.get("device.bus", "")
        icon = get_sink_icon(s_name, desc, form_factor, bus)
        
        is_default = (s_name == default_sink_name)
        state = s.get("state", "SUSPENDED")
        
        # Calcular volumen del sink
        vol_dict = s.get("volume", {})
        vols = []
        for ch, vdata in vol_dict.items():
            if isinstance(vdata, dict) and "value" in vdata:
                vols.append(vdata["value"] / 65536.0)
        sink_vol = sum(vols) / len(vols) if vols else 1.0
        sink_muted = bool(s.get("mute", False))
        
        sink_battery = None
        if "bluez" in s_name:
            try:
                mac_part = s_name.replace("bluez_output.", "").split(".")[0].replace("_", ":")
                sink_battery = get_device_battery(mac_part)
            except Exception:
                pass

        sink_obj = {
            "id": s_id,
            "name": s_name,
            "description": display_name,
            "icon": icon,
            "isDefault": is_default,
            "state": state,
            "volume": round(sink_vol, 3),
            "muted": sink_muted,
            "battery": sink_battery
        }
        
        if is_default:
            master_level = sink_vol
            master_muted = sink_muted
            master_state = state
            
        sinks_map[s_id] = sink_obj
        sinks_map[s_name] = sink_obj
        parsed_sinks.append(sink_obj)

    # Obtener Sink Inputs (Aplicaciones)
    inputs_raw = run_cmd(["pactl", "-f", "json", "list", "sink-inputs"])
    inputs_data = []
    try:
        if inputs_raw:
            inputs_data = json.loads(inputs_raw)
    except Exception:
        inputs_data = []

    parsed_apps = []
    apps_on_default = []
    playing_on_default = False

    for app in inputs_data:
        app_id = app.get("index")
        props = app.get("properties", {})
        app_name = props.get("application.name", "")
        if not app_name:
            app_name = props.get("node.name", props.get("media.name", f"App #{app_id}"))
        
        # Limpieza de nombres comunes como PipeWire ALSA [speaker-test]
        clean_name = re.sub(r"^PipeWire ALSA \[(.*)\]$", r"\1", app_name)
        
        binary_name = props.get("application.process.binary", "")
        icon = get_app_icon(clean_name, binary_name)
        
        # Volumen de la app
        vol_dict = app.get("volume", {})
        vols = []
        for ch, vdata in vol_dict.items():
            if isinstance(vdata, dict) and "value" in vdata:
                vols.append(vdata["value"] / 65536.0)
        app_vol = sum(vols) / len(vols) if vols else 1.0
        app_muted = bool(app.get("mute", False))
        corked = bool(app.get("corked", False))
        
        assigned_sink_id = app.get("sink")
        assigned_sink = sinks_map.get(assigned_sink_id, {})
        assigned_sink_name = assigned_sink.get("name", "")
        
        is_on_default = (assigned_sink_name == default_sink_name or assigned_sink.get("isDefault", False))
        if is_on_default:
            apps_on_default.append(clean_name)
            if not corked:
                playing_on_default = True
        
        parsed_apps.append({
            "id": app_id,
            "name": clean_name,
            "icon": icon,
            "volume": round(app_vol, 3),
            "muted": app_muted,
            "corked": corked,
            "sinkId": assigned_sink_id,
            "sinkName": assigned_sink_name,
            "sinkDesc": assigned_sink.get("description", "Salida"),
            "sinkIcon": assigned_sink.get("icon", "󰓃")
        })

    is_occupied = len(apps_on_default) > 0
    is_playing = playing_on_default or master_state == "RUNNING"
    primary_app = apps_on_default[0] if apps_on_default else ""

    result = {
        "master": {
            "volume": round(master_level, 3),
            "muted": master_muted,
            "volumeIcon": get_volume_icon(master_level, master_muted),
            "sinkName": default_sink_name,
            "sinkDesc": sinks_map.get(default_sink_name, {}).get("description", "Speakers"),
            "sinkIcon": sinks_map.get(default_sink_name, {}).get("icon", "󰓃"),
            "deviceIcon": sinks_map.get(default_sink_name, {}).get("icon", "󰓃"),
            "isOccupied": is_occupied,
            "isPlaying": is_playing,
            "activeApp": primary_app,
            "activeAppsCount": len(apps_on_default)
        },
        "sinks": parsed_sinks,
        "apps": parsed_apps
    }
    print(json.dumps(result))

def set_master_sink(sink_target):
    # 1. Establecer como default en pactl
    subprocess.run(["pactl", "set-default-sink", str(sink_target)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    
    # 2. Mover todas las aplicaciones activas a este sink
    try:
        inputs_raw = run_cmd(["pactl", "-f", "json", "list", "sink-inputs"])
        if inputs_raw:
            inputs_data = json.loads(inputs_raw)
            for app in inputs_data:
                app_id = app.get("index")
                if app_id is not None:
                    subprocess.run(["pactl", "move-sink-input", str(app_id), str(sink_target)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception:
        pass

def move_app_sink(app_id, sink_target):
    subprocess.run(["pactl", "move-sink-input", str(app_id), str(sink_target)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def set_app_volume(app_id, volume_float):
    try:
        vol = float(volume_float)
        vol_pct = f"{int(vol * 100)}%"
        subprocess.run(["pactl", "set-sink-input-volume", str(app_id), vol_pct], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception:
        pass

def toggle_app_mute(app_id):
    subprocess.run(["pactl", "set-sink-input-mute", str(app_id), "toggle"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def set_master_volume(vol_float):
    try:
        vol = float(vol_float)
        subprocess.run(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", f"{vol:.2f}"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception:
        pass

def set_sink_volume(sink_target, volume_float):
    try:
        vol = float(volume_float)
        vol_pct = f"{int(vol * 100)}%"
        subprocess.run(["pactl", "set-sink-volume", str(sink_target), vol_pct], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception:
        pass

def toggle_sink_mute(sink_target):
    subprocess.run(["pactl", "set-sink-mute", str(sink_target), "toggle"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def toggle_master_mute():
    subprocess.run(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

BT_SCAN_PID_FILE = "/tmp/pom2-bt-scan.pid"
MAC_RE = re.compile(r"^[0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2}){5}$")

def _validate_mac(mac):
    s = str(mac or "").strip()
    return s if MAC_RE.match(s) else None

def _run_bt(args, timeout=12):
    try:
        res = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=timeout)
        if res.returncode == 0:
            return {"ok": True, "error": ""}
        msg = (res.stderr or res.stdout or "").strip().splitlines()
        return {"ok": False, "error": msg[-1] if msg else "Error en bluetoothctl"}
    except subprocess.TimeoutExpired:
        return {"ok": False, "error": "Tiempo de espera agotado"}
    except Exception as e:
        return {"ok": False, "error": str(e)}

def _get_sysfs_battery(mac):
    try:
        clean_mac_sys = mac.lower().replace(":", "_")
        if os.path.exists("/sys/class/power_supply"):
            for entry in os.listdir("/sys/class/power_supply"):
                if clean_mac_sys in entry.lower():
                    cap_file = os.path.join("/sys/class/power_supply", entry, "capacity")
                    if os.path.exists(cap_file):
                        with open(cap_file, "r") as f:
                            return int(f.read().strip())
    except Exception:
        pass
    return None

def _get_upower_batteries():
    up_out = run_cmd(["upower", "-d"])
    if not up_out:
        return {}
    result = {}
    for block in up_out.split("Device:"):
        m_mac = re.search(r"([0-9a-fA-F]{2}(?:_[0-9a-fA-F]{2}){5})", block)
        m_pct = re.search(r"percentage:\s*(\d+)%", block)
        if m_mac and m_pct:
            result[m_mac.group(1).lower().replace("_", ":")] = int(m_pct.group(1))
    return result

def _get_bt_icon(bt_icon, raw_name):
    text = f"{bt_icon} {raw_name}".lower()
    if "speaker" in text or "soundbar" in text or "bocina" in text or "audio-card" in text:
        return "󰓃"
    if "keyboard" in text or "teclado" in text:
        return "󰌌"
    if "mouse" in text:
        return "󰍽"
    if "phone" in text or "galaxy" in text or "iphone" in text:
        return "󰏲"
    if "head" in text or "ear" in text or "audio" in text:
        return "󰋋"
    return "󰂯"

def get_bt_status():
    raw = run_cmd(["busctl", "call", "--json=short", "org.bluez", "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects"])
    if not raw:
        return {"powered": False, "discovering": False, "pairedDevices": [], "availableDevices": [], "devices": []}
    try:
        objs = json.loads(raw)["data"][0]
    except Exception:
        return {"powered": False, "discovering": False, "pairedDevices": [], "availableDevices": [], "devices": []}

    powered = False
    discovering = False
    paired_devices = []
    available_devices = []
    upower_cache = None

    for ifaces in objs.values():
        if "org.bluez.Adapter1" in ifaces:
            adapter = ifaces["org.bluez.Adapter1"]
            powered = powered or bool(adapter.get("Powered", {}).get("data", False))
            discovering = discovering or bool(adapter.get("Discovering", {}).get("data", False))

        if "org.bluez.Device1" not in ifaces:
            continue
        dev = ifaces["org.bluez.Device1"]
        mac = str(dev.get("Address", {}).get("data", "")).strip()
        if not mac:
            continue

        raw_name = str(dev.get("Alias", {}).get("data") or dev.get("Name", {}).get("data") or mac).strip()
        is_paired = bool(dev.get("Paired", {}).get("data", False))
        connected = bool(dev.get("Connected", {}).get("data", False))
        bt_icon = str(dev.get("Icon", {}).get("data", ""))

        battery = None
        if connected:
            bat_val = ifaces.get("org.bluez.Battery1", {}).get("Percentage", {}).get("data")
            if bat_val is not None:
                battery = int(bat_val)
            else:
                battery = _get_sysfs_battery(mac)
            if battery is None:
                if upower_cache is None:
                    upower_cache = _get_upower_batteries()
                battery = upower_cache.get(mac.lower())

        clean_mac_pattern = mac.replace(":", "-").lower()
        is_generic_mac = raw_name.lower().replace(":", "-") == clean_mac_pattern

        dev_obj = {
            "mac": mac,
            "name": raw_name,
            "connected": connected,
            "paired": is_paired,
            "icon": _get_bt_icon(bt_icon, raw_name),
            "battery": battery,
            "isGeneric": is_generic_mac
        }

        if is_paired:
            paired_devices.append(dev_obj)
        else:
            available_devices.append(dev_obj)

    paired_devices.sort(key=lambda d: (not d["connected"], d["name"].lower()))
    available_devices.sort(key=lambda d: (d["isGeneric"], d["name"].lower()))
    available_devices = available_devices[:15]

    return {
        "powered": powered,
        "discovering": discovering,
        "pairedDevices": paired_devices,
        "availableDevices": available_devices,
        "devices": paired_devices + available_devices
    }

def bt_connect(mac):
    valid = _validate_mac(mac)
    if not valid:
        return {"ok": False, "error": "MAC inválida"}
    return _run_bt(["bluetoothctl", "connect", valid], timeout=12)

def bt_pair_and_connect(mac):
    valid = _validate_mac(mac)
    if not valid:
        return {"ok": False, "error": "MAC inválida"}
    res = _run_bt(["bluetoothctl", "pair", valid], timeout=12)
    if not res["ok"]:
        return res
    _run_bt(["bluetoothctl", "trust", valid], timeout=5)
    return _run_bt(["bluetoothctl", "connect", valid], timeout=12)

def bt_disconnect(mac):
    valid = _validate_mac(mac)
    if not valid:
        return {"ok": False, "error": "MAC inválida"}
    return _run_bt(["bluetoothctl", "disconnect", valid], timeout=10)

def stop_scan_processes():
    if os.path.exists(BT_SCAN_PID_FILE):
        try:
            with open(BT_SCAN_PID_FILE, "r") as f:
                pid = int(f.read().strip())
            cmdline_path = f"/proc/{pid}/cmdline"
            if os.path.exists(cmdline_path):
                with open(cmdline_path, "rb") as cf:
                    cmd = cf.read().decode("utf-8", errors="ignore")
                if "bluetoothctl" in cmd:
                    os.kill(pid, signal.SIGTERM)
        except Exception:
            pass
        try:
            os.remove(BT_SCAN_PID_FILE)
        except Exception:
            pass
    subprocess.run(["bluetoothctl", "scan", "off"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=4)

def _start_scan_process():
    stop_scan_processes()
    proc = subprocess.Popen(
        ["bluetoothctl", "--timeout", "25", "scan", "on"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True
    )
    try:
        with open(BT_SCAN_PID_FILE, "w") as f:
            f.write(str(proc.pid))
    except Exception:
        pass
    return {"ok": True, "error": ""}

def bt_power(state):
    turn_on = state in ("on", "true", "1")
    if turn_on:
        subprocess.run(["rfkill", "unblock", "bluetooth"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return _run_bt(["bluetoothctl", "power", "on"], timeout=6)
    stop_scan_processes()
    return _run_bt(["bluetoothctl", "power", "off"], timeout=6)

def bt_scan(action):
    st = get_bt_status()
    is_powered = st["powered"]
    is_discovering = st["discovering"]

    if action in ("off", "stop", "cancel"):
        stop_scan_processes()
        return {"ok": True, "error": ""}
    if action == "toggle" and is_discovering:
        stop_scan_processes()
        return {"ok": True, "error": ""}
    if action in ("toggle", "on", "start"):
        if not is_powered:
            subprocess.run(["rfkill", "unblock", "bluetooth"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            res = _run_bt(["bluetoothctl", "power", "on"], timeout=6)
            if not res["ok"]:
                return res
        return _start_scan_process()
    stop_scan_processes()
    return {"ok": True, "error": ""}

if __name__ == "__main__":
    if len(sys.argv) < 2:
        get_status()
        sys.exit(0)

    action = sys.argv[1]
    if action == "status":
        get_status()
    elif action == "bt-status":
        print(json.dumps(get_bt_status()))
    elif action == "bt-connect" and len(sys.argv) >= 3:
        print(json.dumps(bt_connect(sys.argv[2])))
    elif action == "bt-pair-connect" and len(sys.argv) >= 3:
        print(json.dumps(bt_pair_and_connect(sys.argv[2])))
    elif action == "bt-disconnect" and len(sys.argv) >= 3:
        print(json.dumps(bt_disconnect(sys.argv[2])))
    elif action == "bt-power" and len(sys.argv) >= 3:
        print(json.dumps(bt_power(sys.argv[2])))
    elif action == "bt-scan":
        scan_arg = sys.argv[2] if len(sys.argv) >= 3 else "toggle"
        print(json.dumps(bt_scan(scan_arg)))
    elif action == "set-master-volume" and len(sys.argv) >= 3:
        set_master_volume(sys.argv[2])
    elif action == "toggle-master-mute":
        toggle_master_mute()
    elif action == "set-sink-volume" and len(sys.argv) >= 4:
        set_sink_volume(sys.argv[2], sys.argv[3])
    elif action == "toggle-sink-mute" and len(sys.argv) >= 3:
        toggle_sink_mute(sys.argv[2])
    elif action == "set-master-sink" and len(sys.argv) >= 3:
        set_master_sink(sys.argv[2])
    elif action == "set-app-volume" and len(sys.argv) >= 4:
        set_app_volume(sys.argv[2], sys.argv[3])
    elif action == "toggle-app-mute" and len(sys.argv) >= 3:
        toggle_app_mute(sys.argv[2])
    elif action == "move-app-sink" and len(sys.argv) >= 4:
        move_app_sink(sys.argv[2], sys.argv[3])
    else:
        get_status()
