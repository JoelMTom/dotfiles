"""Bridge chadwm's X11 tags, Linux counters and Dunst to QuickShell."""

import json
import os
from pathlib import Path
import select
import shutil
import signal
import sys
import time

import dbus
from Xlib import X, XK, display, error, protocol


def find_bar(root):
    for window in root.query_tree().children:
        try:
            if window.get_wm_class() == ("dwm", "dwm"):
                return window
        except error.BadWindow:
            continue


def switch_tag(connection, root, index, modifiers):
    # This chadwm fork publishes _NET_CURRENT_DESKTOP but handles switches
    # through its Super+number bindings. Address the WM, never the focused app.
    event = protocol.event.KeyPress(
        time=X.CurrentTime, root=root, window=root, child=X.NONE,
        root_x=0, root_y=0, event_x=0, event_y=0, same_screen=True,
        state=X.Mod4Mask | (modifiers & (X.ShiftMask | X.ControlMask)),
        detail=connection.keysym_to_keycode(XK.string_to_keysym(str(index + 1))),
    )
    root.send_event(event, event_mask=X.SubstructureRedirectMask)
    connection.flush()


def cpu_ticks():
    with open("/proc/stat") as f:
        ticks = list(map(int, f.readline().split()[1:9]))
    return sum(ticks), ticks[3] + ticks[4]


def read_brightness():
    backlight = next(Path("/sys/class/backlight").glob("*"), None)
    if not backlight:
        return None
    try:
        return round(100 * int((backlight / "brightness").read_text())
                     / int((backlight / "max_brightness").read_text()))
    except (OSError, ValueError, ZeroDivisionError):
        return None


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


def metrics(previous):
    total, idle = cpu_ticks()
    rx, tx = net_bytes()
    now = time.monotonic()
    elapsed = total - previous[0]
    cpu = round(100 * (1 - (idle - previous[1]) / elapsed)) if elapsed else 0
    net_elapsed = max(0.1, now - previous[4])
    memory = {}
    for line in Path("/proc/meminfo").read_text().splitlines():
        key, value = line.split(":")
        if key in ("MemTotal", "MemAvailable"):
            memory[key] = int(value.split()[0]) / 1024**2
    disk = shutil.disk_usage(Path.home())
    brightness = read_brightness()
    return (total, idle, rx, tx, now), dict(
        cpu=cpu, memory=memory["MemTotal"] - memory["MemAvailable"],
        total=memory["MemTotal"], disk=disk.used / disk.total,
        free=disk.free / 1024**3, brightness=brightness,
        net_rx=round((rx - previous[2]) / net_elapsed / 1024),
        net_tx=round((tx - previous[3]) / net_elapsed / 1024),
        uptime=int(float(Path("/proc/uptime").read_text().split()[0]) / 60),
    )


def notifications(bus, show_history, action):
    interface = "org.dunstproject.cmd0"
    try:
        obj = bus.get_object("org.freedesktop.Notifications", "/org/freedesktop/Notifications",
                             introspect=False)
        props = dbus.Interface(obj, "org.freedesktop.DBus.Properties")
        cmd = dbus.Interface(obj, interface)
        state = props.GetAll(interface, timeout=1)
        if action == "pause":
            props.Set(interface, "paused", dbus.Boolean(not state["paused"], variant_level=1))
        elif action == "clear":
            cmd.NotificationClearHistory()
        elif action.startswith("remove "):
            cmd.NotificationRemoveFromHistory(dbus.UInt32(action.split()[1]))
        if action and action not in ("history", "hide"):
            state = props.GetAll(interface)
        items = cmd.NotificationListHistory() if show_history else []
        return dict(paused=bool(state["paused"]), waiting=int(state["waitingLength"]),
                    history=[{k: item.get(k, "") for k in ("id", "appname", "summary", "body")}
                             for item in items[:50]])
    except (dbus.DBusException, KeyError):
        return dict(paused=None, waiting=0, history=[])


def main():
    connection = display.Display()
    root = connection.screen().root
    atom = connection.intern_atom
    current = atom("_NET_CURRENT_DESKTOP")
    clients = atom("_NET_CLIENT_LIST")
    active = atom("_NET_ACTIVE_WINDOW")
    tags = atom("_NET_CLIENT_INFO")
    fullscreen = atom("_NET_WM_STATE_FULLSCREEN")
    wm_state = atom("_NET_WM_STATE")

    def values(window, name):
        prop = window.get_full_property(name, X.AnyPropertyType)
        return prop.value if prop else []

    def desktop(bar):
        geometry = bar.get_geometry()
        occupied = 0
        hidden = geometry.y < 0
        focused = values(root, active)
        for xid in values(root, clients):
            try:
                window = connection.create_resource_object("window", xid)
                info = values(window, tags)
                if info:
                    occupied |= info[0]
                if xid in focused and fullscreen in values(window, wm_state):
                    hidden = True
            except error.BadWindow:
                pass
        return dict(x=geometry.x, y=geometry.y, w=geometry.width, h=geometry.height,
                    hidden=hidden, tag=(values(root, current) or [0])[0], occupied=occupied)

    bus = dbus.SessionBus()
    root.change_attributes(event_mask=X.PropertyChangeMask)
    previous = (*cpu_ticks(), *net_bytes(), time.monotonic())
    state = {"wm": {"hidden": True}}
    bar = None
    show_history = False
    commands = b""
    deadline = 0
    signal.signal(signal.SIGTERM, lambda *_: sys.exit())
    try:
        while True:
            action = ""
            if not bar:
                bar = find_bar(root)
                if bar:
                    # Keep chadwm's reserved space, tray and per-tag bar toggle.
                    bar.change_attributes(event_mask=X.StructureNotifyMask)
                    # Restore the native bar even if the bridge crashes.
                    bar.change_save_set(X.SetModeInsert)
                    bar.unmap()
                    deadline = 0
            # Several commands can arrive in one write (e.g. close and switch
            # tags). Don't leave a second line hidden in a buffered readline.
            if b"\n" not in commands and not connection.pending_events():
                timeout = max(0, deadline - time.monotonic())
                ready, _, _ = select.select([connection, sys.stdin], [], [], min(timeout, 0.15))
                if sys.stdin in ready:
                    chunk = os.read(sys.stdin.fileno(), 4096)
                    if not chunk:
                        return
                    commands += chunk
            if b"\n" in commands:
                line, commands = commands.split(b"\n", 1)
                action = line.decode()
                if action.startswith("tag "):
                    _, index, mods = action.split()
                    if 0 <= int(index) < 5:
                        switch_tag(connection, root, int(index), int(mods))
                    continue
                if action in ("history", "hide"):
                    show_history = action == "history"
                if action == "refresh":
                    deadline = 0

            dirty = False
            while connection.pending_events():
                event = connection.next_event()
                if event.type == X.DestroyNotify and event.window == bar:
                    bar = None
                    dirty = True
                if event.type == X.MapNotify and event.window == bar:
                    bar.unmap()
                if event.type == X.ConfigureNotify or (
                        event.type == X.PropertyNotify and event.atom in (current, clients, active)):
                    dirty = True

            brightness = read_brightness()
            if ("stats" in state and brightness is not None
                    and state["stats"].get("brightness") != brightness):
                state["stats"]["brightness"] = brightness
                print(json.dumps({"stats": state["stats"]}), flush=True)

            sample = time.monotonic() >= deadline
            if sample:
                previous, state["stats"] = metrics(previous)
                deadline = time.monotonic() + 2
            if sample or action:
                notices = notifications(bus, show_history, action)
                if notices != state.get("notifications"):
                    state["notifications"] = notices
                    print(json.dumps({"notifications": notices}), flush=True)
            if dirty or sample:
                try:
                    data = desktop(bar) if bar else {"hidden": True}
                except error.BadWindow:
                    bar = None
                    data = {"hidden": True}
                if sample or data != state["wm"]:
                    state["wm"] = data
                    print(json.dumps({"wm": data, "stats": state["stats"]}), flush=True)
    finally:
        if bar:
            bar.map()
            connection.sync()


if __name__ == "__main__":
    main()
