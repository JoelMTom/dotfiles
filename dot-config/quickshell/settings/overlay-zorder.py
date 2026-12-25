#!/usr/bin/env python3
"""Keep QuickShell overlay windows above normal application windows."""

import os
import signal
import time
from pathlib import Path

from Xlib import X, display

OVERLAY_NAMES = ("Power corner", "Brightness OSD", "Volume OSD", "Tokyo bar")


def main():
    connection = display.Display()
    root = connection.screen().root
    client_list_atom = connection.intern_atom("_NET_CLIENT_LIST")
    signal.signal(signal.SIGTERM, lambda *_: exit(0))
    lock_flag = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "quickshell-locked"

    while True:
        time.sleep(0.1)
        if lock_flag.exists():
            continue
        try:
            children = root.query_tree().children
            prop = root.get_full_property(client_list_atom, X.AnyPropertyType)
            clients = set(int(xid) for xid in prop.value) if prop else set()

            overlays = {}
            for index, window in enumerate(children):
                try:
                    name = window.get_wm_name()
                except Exception:
                    continue
                if name in OVERLAY_NAMES:
                    overlays[name] = (index, window)

            if not overlays:
                continue

            normal_max = -1
            for index, window in enumerate(children):
                if window.id in clients and window.id not in {
                    item[1].id for item in overlays.values()
                }:
                    normal_max = max(normal_max, index)

            overlay_min = min(item[0] for item in overlays.values())
            if normal_max > overlay_min:
                for name in OVERLAY_NAMES:
                    item = overlays.get(name)
                    if item:
                        item[1].configure(stack_mode=X.Above)
                connection.flush()
        except Exception:
            continue


if __name__ == "__main__":
    main()
