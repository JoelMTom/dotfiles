#!/usr/bin/env python3
"""Keep the cached lock backdrop in sync with the live QuickShell wallpaper."""

import os
import signal
import subprocess
import time
from pathlib import Path

from Xlib import display

CACHE_HOME = Path(os.environ.get("XDG_CACHE_HOME", str(Path.home() / ".cache")))
CONFIG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", str(Path.home() / ".config")))
LOCK_IMAGE = CACHE_HOME / "quickshell" / "lockscreen.png"
THEME_ENV = CONFIG_HOME / "theme" / "lockscreen.env"
GENERATOR = Path.home() / ".config" / "power" / "lock-background"


def wallpaper_window_id():
    try:
        connection = display.Display()
        for window in connection.screen().root.query_tree().children:
            try:
                if window.get_wm_name() == "Tokyo wallpaper":
                    return window.id
            except Exception:
                continue
        connection.close()
    except Exception:
        pass
    return None


def main():
    signal.signal(signal.SIGTERM, lambda *_: exit(0))
    last_theme = None
    last_window = None

    while True:
        try:
            theme_mtime = THEME_ENV.stat().st_mtime if THEME_ENV.exists() else 0.0
            window = wallpaper_window_id()
            theme_changed = last_theme is not None and theme_mtime != last_theme
            if window and (
                last_window is None
                or window != last_window
                or theme_changed
                or not LOCK_IMAGE.exists()
            ):
                if last_window is None:
                    time.sleep(1.5)
                elif theme_changed:
                    time.sleep(1.0)
                subprocess.run(
                    [str(GENERATOR)],
                    timeout=8,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                )
                last_theme = theme_mtime
                last_window = window
        except Exception:
            pass
        time.sleep(1.0)


if __name__ == "__main__":
    main()
