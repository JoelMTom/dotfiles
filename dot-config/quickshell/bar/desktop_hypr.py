"""Bridge Hyprland workspaces, Linux counters and Dunst to QuickShell."""

import json
import os
import select
import signal
import subprocess
import sys
import time

import dbus

from desktop import cpu_ticks, metrics, net_bytes, notifications, read_brightness


def hyprctl_json(*args):
    try:
        result = subprocess.run(
            ["hyprctl", "-j", *args],
            capture_output=True, text=True, timeout=1.0)
        if result.returncode == 0 and result.stdout.strip():
            return json.loads(result.stdout)
    except Exception:
        pass
    return None


def hyprland_wm():
    monitors = hyprctl_json("monitors") or []
    workspaces = hyprctl_json("workspaces") or []
    monitor = next((m for m in monitors if m.get("focused")),
                   monitors[0] if monitors else {})
    active = monitor.get("activeWorkspace") or {}
    active_id = int(active.get("id") or 1)
    width = float(monitor.get("width") or 1920)
    scale = float(monitor.get("scale") or 1.0)
    logical_width = round(width / scale) if scale > 0 else round(width)

    occupied = 0
    hidden = False
    for workspace in workspaces:
        workspace_id = int(workspace.get("id") or 0)
        if 1 <= workspace_id <= 5 and int(workspace.get("windows") or 0) > 0:
            occupied |= 1 << (workspace_id - 1)
        if workspace_id == active_id and workspace.get("hasfullscreen"):
            hidden = True

    return {
        "x": 0,
        "y": 0,
        "w": logical_width,
        "h": 48,
        "hidden": hidden,
        "tag": max(0, min(4, active_id - 1)),
        "occupied": occupied,
    }


def main():
    bus = dbus.SessionBus()
    previous = (*cpu_ticks(), *net_bytes(), time.monotonic())
    state = {"wm": {"hidden": True}}
    show_history = False
    commands = b""
    deadline = 0.0
    next_wm = 0.0
    signal.signal(signal.SIGTERM, lambda *_: sys.exit())

    try:
        while True:
            action = ""
            if b"\n" not in commands:
                ready, _, _ = select.select([sys.stdin], [], [], 0.15)
                if sys.stdin in ready:
                    chunk = os.read(sys.stdin.fileno(), 4096)
                    if not chunk:
                        return
                    commands += chunk
            if b"\n" in commands:
                line, commands = commands.split(b"\n", 1)
                action = line.decode("utf-8", "replace").strip()
                if action.startswith("tag "):
                    parts = action.split()
                    if len(parts) >= 2 and parts[1].isdigit():
                        target = int(parts[1]) + 1
                        mods = int(parts[2]) if len(parts) > 2 and parts[2].isdigit() else 0
                        dispatcher = "movetoworkspace" if mods & 1 else "workspace"
                        if mods & 4:
                            dispatcher = "movetoworkspacesilent" if mods & 1 else "workspace"
                        subprocess.run(
                            ["hyprctl", "dispatch", dispatcher, str(target)],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    continue
                if action in ("history", "hide"):
                    show_history = action == "history"
                if action == "refresh":
                    deadline = 0.0

            now = time.monotonic()
            brightness = read_brightness()
            if ("stats" in state and brightness is not None
                    and state["stats"].get("brightness") != brightness):
                state["stats"]["brightness"] = brightness
                print(json.dumps({"stats": state["stats"]}), flush=True)

            wm_changed = False
            if action or now >= next_wm:
                wm = hyprland_wm()
                next_wm = now + 0.35
                if wm != state.get("wm"):
                    state["pending_wm"] = wm
                    wm_changed = True

            sample = now >= deadline
            if sample:
                previous, state["stats"] = metrics(previous)
                deadline = time.monotonic() + 2.0
            if sample or action:
                notices = notifications(bus, show_history, action)
                if notices != state.get("notifications"):
                    state["notifications"] = notices
                    print(json.dumps({"notifications": notices}), flush=True)

            if wm_changed or sample:
                if wm_changed:
                    state["wm"] = state.pop("pending_wm")
                payload = {"wm": state.get("wm", {"hidden": True})}
                if "stats" in state:
                    payload["stats"] = state["stats"]
                print(json.dumps(payload), flush=True)
    finally:
        bus.close()


if __name__ == "__main__":
    main()
