"""Lightweight metrics bridge for the QuickShell wallpaper."""

import json
import os
import re
import shutil
import socket
import struct
import subprocess
import threading
import time
from pathlib import Path

try:
    from Xlib import X, display
except Exception:
    X = None


def cpu_ticks():
    with open("/proc/stat") as f:
        fields = list(map(int, f.readline().split()[1:9]))
    return sum(fields), fields[3] + fields[4]


def memory_info():
    values = {}
    for line in Path("/proc/meminfo").read_text().splitlines():
        key, value = line.split(":")
        if key in ("MemTotal", "MemAvailable"):
            values[key] = int(value.split()[0]) / 1024**2
    return values


def read_brightness():
    backlight = next(Path("/sys/class/backlight").glob("*"), None)
    if not backlight:
        return None
    try:
        return round(100 * int((backlight / "brightness").read_text())
                     / int((backlight / "max_brightness").read_text()))
    except (OSError, ValueError, ZeroDivisionError):
        return None


def read_battery():
    for battery in sorted(Path("/sys/class/power_supply").glob("BAT*")):
        try:
            capacity = int((battery / "capacity").read_text().strip())
            status = (battery / "status").read_text().strip()
            return capacity, status == "Charging"
        except (OSError, ValueError):
            continue
    return None, False


def read_temp():
    temps = []
    for zone in Path("/sys/class/thermal").glob("thermal_zone*/temp"):
        try:
            value = int(zone.read_text().strip())
            if value > 200:
                value /= 1000
            if 15 <= value <= 115:
                temps.append(value)
        except (OSError, ValueError):
            continue
    return round(max(temps), 1) if temps else None


def net_bytes():
    rx = tx = 0
    try:
        for line in Path("/proc/net/dev").read_text().splitlines()[2:]:
            name, data = line.split(":", 1)
            if name.strip() == "lo":
                continue
            fields = data.split()
            rx += int(fields[0])
            tx += int(fields[8])
    except (OSError, ValueError, IndexError):
        pass
    return rx, tx


_host_cache = {}
_lookup_lock = threading.Lock()
_lookup_pending = set()


def whois_query(server, query, timeout=0.8):
    chunks = []
    try:
        with socket.create_connection((server, 43), timeout=timeout) as conn:
            conn.settimeout(timeout)
            conn.sendall((query + "\r\n").encode())
            while True:
                try:
                    chunk = conn.recv(4096)
                except socket.timeout:
                    break
                if not chunk:
                    break
                chunks.append(chunk)
    except OSError:
        pass
    return b"".join(chunks).decode(errors="replace")


def normalize_network_owner(value):
    value = re.sub(r"\s+", " ", value).strip(" .")
    owner = re.sub(
        r",?\s*(?:inc\.?|incorporated|llc|l\.l\.c\.?|ltd\.?|limited|"
        r"corp\.?|corporation|co\.?|company|gmbh|ag|s\.a\.?|s\.r\.l\.?|"
        r"b\.v\.?|n\.v\.?|plc|sas|sarl|pty\.?\s+ltd\.?)$",
        "", value, flags=re.IGNORECASE).strip(" ,.")
    return owner or value


def lookup_network_owner(ip):
    text = whois_query("whois.iana.org", ip)
    referral = ""
    for line in text.splitlines():
        if line.lower().startswith("refer:"):
            referral = line.split(":", 1)[1].strip()
            break
    if referral:
        text = whois_query(referral, ip)
    fields = {}
    for line in text.splitlines():
        if ":" not in line:
            continue
        key, value = line.split(":", 1)
        key = key.strip().lower()
        value = value.strip()
        if value and key in ("orgname", "org-name", "owner", "descr", "netname"):
            fields.setdefault(key, value)
    owner = (fields.get("orgname") or fields.get("org-name")
             or fields.get("owner") or fields.get("descr")
             or fields.get("netname") or "")
    return normalize_network_owner(owner) if owner else ""


def reverse_hostname(ip):
    host = ""
    try:
        result = subprocess.run(
            ["getent", "hosts", ip],
            capture_output=True, text=True, timeout=0.4)
        if result.returncode == 0:
            parts = result.stdout.split()
            if len(parts) > 1:
                candidate = parts[1].strip().rstrip(".")
                if candidate and candidate != ip and candidate != "_gateway":
                    host = candidate
    except Exception:
        pass
    return host


def finish_host_lookup(ip):
    value = lookup_network_owner(ip) or reverse_hostname(ip) or ip
    with _lookup_lock:
        _host_cache[ip] = (
            value, time.monotonic() + (600 if value != ip else 120))
        _lookup_pending.discard(ip)


def resolve_hostname(ip):
    now = time.monotonic()
    with _lookup_lock:
        cached = _host_cache.get(ip)
        if cached and now < cached[1]:
            return cached[0]
        if ip in _lookup_pending:
            return cached[0] if cached else ip
        _lookup_pending.add(ip)
    threading.Thread(
        target=finish_host_lookup, args=(ip,), daemon=True).start()
    return cached[0] if cached else ip


def default_gateway():
    try:
        for line in Path("/proc/net/route").read_text().splitlines()[1:]:
            fields = line.split()
            if len(fields) > 2 and fields[1] == "00000000":
                return socket.inet_ntoa(struct.pack("<L", int(fields[2], 16)))
    except (OSError, ValueError, struct.error):
        pass
    return ""


def active_tcp_connections():
    try:
        result = subprocess.run(
            ["ss", "-Htin", "state", "established"],
            capture_output=True, text=True, timeout=1.0)
    except Exception:
        return {}
    connections = {}
    current_ip = None

    def endpoint_ip(value):
        host = value.rsplit(":", 1)[0].strip("[]")
        if "%" in host:
            host = host.split("%", 1)[0]
        return host

    for line in result.stdout.splitlines():
        if line.startswith(("\t", " ")):
            if not current_ip:
                continue
            rx_match = re.search(r"bytes_received:(\d+)", line)
            tx_match = re.search(r"bytes_sent:(\d+)", line)
            if not rx_match or not tx_match:
                continue
            old_rx, old_tx, count = connections.get(current_ip, (0, 0, 0))
            connections[current_ip] = (
                old_rx + int(rx_match.group(1)),
                old_tx + int(tx_match.group(1)),
                count + 1,
            )
            continue

        parts = line.split()
        if len(parts) < 4:
            current_ip = None
            continue
        ip = endpoint_ip(parts[3])
        if (not ip or ip.startswith("127.") or ip in ("::1", "::", "0.0.0.0", "*")
                or ip.startswith("fe80:") or ip.startswith("169.254.")):
            current_ip = None
        else:
            current_ip = ip
    return connections


def x_connection():
    if x_connection.connection is None:
        connection = display.Display()
        root = connection.screen().root
        atoms = (
            root,
            connection.intern_atom("_NET_ACTIVE_WINDOW"),
            connection.intern_atom("_NET_WM_STATE"),
            connection.intern_atom("_NET_WM_STATE_FULLSCREEN"),
        )
        x_connection.connection = connection
        x_connection.atoms = atoms
    return x_connection.connection, x_connection.atoms


x_connection.connection = None


def reset_x_connection():
    x_connection.connection = None


HYPRLAND = bool(os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")) or "hyprland" in os.environ.get(
    "XDG_CURRENT_DESKTOP", "").lower()


def hyprland_fullscreen():
    try:
        result = subprocess.run(
            ["hyprctl", "-j", "workspaces"],
            capture_output=True, text=True, timeout=0.5)
        if result.returncode == 0:
            workspaces = json.loads(result.stdout or "[]")
            return any(bool(item.get("hasfullscreen")) for item in workspaces)
    except Exception:
        pass
    return False


def fullscreen_window():
    if HYPRLAND:
        return hyprland_fullscreen()
    if X is None:
        return False
    try:
        connection, atoms = x_connection()
        root, active, wm_state, fullscreen = atoms
        prop = root.get_full_property(active, X.AnyPropertyType)
        if not prop or not prop.value or not prop.value[0]:
            return False
        window = connection.create_resource_object("window", int(prop.value[0]))
        state = window.get_full_property(wm_state, X.AnyPropertyType)
        return bool(state and fullscreen in state.value)
    except Exception:
        reset_x_connection()
        return False


def ensure_wallpaper_bottom():
    if X is None or HYPRLAND:
        return
    try:
        connection, atoms = x_connection()
        root = atoms[0]
        children = root.query_tree().children
        for index, window in enumerate(children):
            try:
                if window.get_wm_name() == "Tokyo wallpaper":
                    if index > 0:
                        window.configure(stack_mode=X.Below)
                        connection.flush()
                    return
            except Exception:
                continue
    except Exception:
        reset_x_connection()


def main():
    previous_ticks, previous_idle = cpu_ticks()
    previous_net = net_bytes()
    previous_net_time = time.monotonic()
    state = {
        "cpu": 0, "memory": 0, "total": 0, "disk": 0, "free": 0,
        "uptime": 0, "load": 0, "temp": None, "brightness": None,
        "battery": None, "charging": False, "net_rx": 0, "net_tx": 0,
        "hostname": socket.gethostname(), "fullscreen": False,
        "gateway": default_gateway(), "net_nodes": [],
        "stats_tick": False, "net_tick": False,
    }
    next_stats = 0.0
    next_net = 0.0
    next_fullscreen = 0.0
    next_lower = 0.0

    while True:
        now = time.monotonic()
        emit = False
        if not HYPRLAND and now >= next_lower:
            ensure_wallpaper_bottom()
            next_lower = now + 0.25
        if now >= next_fullscreen:
            state["fullscreen"] = fullscreen_window()
            next_fullscreen = now + (0.5 if HYPRLAND else 0.25)
        if now >= next_net:
            try:
                rx, tx = net_bytes()
                elapsed = max(0.05, now - previous_net_time)
                state["net_rx"] = round((rx - previous_net[0]) / elapsed / 1024)
                state["net_tx"] = round((tx - previous_net[1]) / elapsed / 1024)
                previous_net = (rx, tx)
                previous_net_time = now
                gateway = state.get("gateway") or default_gateway()
                state["gateway"] = gateway
                previous_connections = state.get("_connections", {})
                current_connections = active_tcp_connections()
                nodes = []
                for ip, (rx_bytes, tx_bytes, count) in current_connections.items():
                    if ip == gateway:
                        continue
                    old_rx, old_tx = previous_connections.get(ip, (rx_bytes, tx_bytes))
                    node_rx = round(max(0, rx_bytes - old_rx) / elapsed / 1024)
                    node_tx = round(max(0, tx_bytes - old_tx) / elapsed / 1024)
                    nodes.append({
                        "ip": ip,
                        "rx": node_rx,
                        "tx": node_tx,
                        "connections": count,
                        "bytes": rx_bytes + tx_bytes,
                    })
                state["_connections"] = {
                    ip: (rx_bytes, tx_bytes)
                    for ip, (rx_bytes, tx_bytes, count) in current_connections.items()
                }
                nodes.sort(key=lambda item: item["bytes"], reverse=True)
                state["net_nodes"] = [
                    {
                        "ip": node["ip"],
                        "host": resolve_hostname(node["ip"]),
                        "rx": node["rx"],
                        "tx": node["tx"],
                        "connections": node["connections"],
                    }
                    for node in nodes[:3]
                ]
                state["net_tick"] = True
                emit = True
            except Exception:
                state["net_tick"] = False
            next_net = now + 0.5
        else:
            state["net_tick"] = False
        if now >= next_stats:
            try:
                total_ticks, idle_ticks = cpu_ticks()
                total_delta = total_ticks - previous_ticks
                idle_delta = idle_ticks - previous_idle
                cpu = round(100 * (1 - idle_delta / total_delta)) if total_delta else 0
                previous_ticks, previous_idle = total_ticks, idle_ticks

                mem = memory_info()
                disk = shutil.disk_usage(Path.home())
                state.update(
                    cpu=max(0, min(100, cpu)),
                    memory=round(mem.get("MemTotal", 0) - mem.get("MemAvailable", 0), 1),
                    total=round(mem.get("MemTotal", 0), 1),
                    disk=round(disk.used / disk.total, 3),
                    free=round(disk.free / 1024**3, 1),
                    uptime=int(float(Path("/proc/uptime").read_text().split()[0]) / 60),
                    load=round(os.getloadavg()[0], 2),
                    temp=read_temp(),
                    brightness=read_brightness(),
                )
                battery, charging = read_battery()
                state["battery"] = battery
                state["charging"] = charging
                state["stats_tick"] = True
            except Exception:
                state["stats_tick"] = False
            emit = True
            next_stats = now + 2.0
        else:
            state["stats_tick"] = False
        if emit:
            print(json.dumps({key: value for key, value in state.items() if not key.startswith("_")}), flush=True)
        time.sleep(0.1)


if __name__ == "__main__":
    main()
