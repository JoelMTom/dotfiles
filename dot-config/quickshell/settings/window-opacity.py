#!/usr/bin/env python3
"""Apply the configured window opacity to X11 clients via _NET_WM_WINDOW_OPACITY."""

import json
import os
import signal
import time
from pathlib import Path

from Xlib import X, Xatom, display

CONFIG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", str(Path.home() / ".config")))
STATE_FILE = CONFIG_HOME / "picom-settings.json"


def read_opacity():
    try:
        data = json.loads(STATE_FILE.read_text())
        return max(0.3, min(1.0, float(data.get("opacity", 1.0))))
    except (OSError, ValueError, TypeError, KeyError):
        return 1.0


def main():
    connection = display.Display()
    root = connection.screen().root
    opacity_atom = connection.intern_atom("_NET_WM_WINDOW_OPACITY")
    client_list_atom = connection.intern_atom("_NET_CLIENT_LIST")
    wm_state_atom = connection.intern_atom("_NET_WM_STATE")
    fullscreen_atom = connection.intern_atom("_NET_WM_STATE_FULLSCREEN")
    signal.signal(signal.SIGTERM, lambda *_: exit(0))

    def apply_opacity(opacity):
        value = int(opacity * 0xFFFFFFFF)
        try:
            prop = root.get_full_property(client_list_atom, X.AnyPropertyType)
            if not prop:
                return
            for xid in prop.value:
                try:
                    window = connection.create_resource_object("window", int(xid))
                    state = window.get_full_property(wm_state_atom, X.AnyPropertyType)
                    if state and fullscreen_atom in state.value:
                        continue
                    current = window.get_full_property(opacity_atom, X.AnyPropertyType)
                    if not current or not current.value or current.value[0] != value:
                        window.change_property(opacity_atom, Xatom.CARDINAL, 32, [value])
                except Exception:
                    continue
            connection.flush()
        except Exception:
            pass

    opacity = read_opacity()
    last_mtime = None
    try:
        last_mtime = STATE_FILE.stat().st_mtime
    except OSError:
        pass
    apply_opacity(opacity)

    while True:
        time.sleep(0.05)
        try:
            mtime = STATE_FILE.stat().st_mtime
            if mtime != last_mtime:
                last_mtime = mtime
                opacity = read_opacity()
                apply_opacity(opacity)
            else:
                # Also catch newly mapped clients and fullscreen changes.
                apply_opacity(opacity)
        except Exception:
            continue


if __name__ == "__main__":
    main()
