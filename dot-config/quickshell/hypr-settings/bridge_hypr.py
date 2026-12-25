"""Exchange live Hyprland settings with QuickShell."""

import json
import os
import select
import signal
import subprocess
import sys
import time
from pathlib import Path

CONFIG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", str(Path.home() / ".config")))
STATE_FILE = CONFIG_HOME / "hypr-settings.json"
EDGE_STATE = CONFIG_HOME / "quickshell-edge.json"
OVERRIDE_FILE = CONFIG_HOME / "theme" / "hyprland-settings.lua"
APPLY_DELAY = 0.08
LAYOUTS = ("dwindle", "master", "scrolling")
EDGE_ANIMATIONS = ("off", "pulse", "comet", "aurora")


def read_edge_animation():
    try:
        data = json.loads(EDGE_STATE.read_text())
        value = data.get("animation") if isinstance(data, dict) else None
        if value in EDGE_ANIMATIONS:
            return value
    except (OSError, ValueError, TypeError):
        pass
    return "off"


def write_edge_animation(value):
    if value not in EDGE_ANIMATIONS:
        return
    try:
        EDGE_STATE.parent.mkdir(parents=True, exist_ok=True)
        temp = EDGE_STATE.with_suffix(".json.tmp")
        temp.write_text(json.dumps({"animation": value}) + "\n")
        temp.replace(EDGE_STATE)
    except OSError:
        pass

DEFAULTS = {
    "gaps_in": 4,
    "gaps_out": 4,
    "border_size": 2,
    "rounding": 10,
    "opacity": 0.96,
    "inactive_opacity": 0.94,
    "blur_enabled": True,
    "blur_size": 4,
    "blur_passes": 2,
    "animations": True,
    "preserve_split": True,
    "layout": "dwindle",
}


def clamp(value, low, high):
    return max(low, min(high, value))


def load_settings():
    settings = dict(DEFAULTS)
    try:
        data = json.loads(STATE_FILE.read_text())
        if isinstance(data, dict):
            for key in ("gaps_in", "gaps_out", "border_size", "rounding",
                        "blur_size", "blur_passes"):
                if key in data:
                    settings[key] = int(data[key])
            for key in ("opacity", "inactive_opacity"):
                if key in data:
                    settings[key] = float(data[key])
            for key in ("blur_enabled", "animations", "preserve_split"):
                if key in data:
                    settings[key] = bool(data[key])
            if data.get("layout") in LAYOUTS:
                settings["layout"] = data["layout"]
    except (OSError, ValueError, TypeError, KeyError):
        pass
    return normalize(settings)


def normalize(settings):
    settings["gaps_in"] = clamp(int(settings["gaps_in"]), 0, 64)
    settings["gaps_out"] = clamp(int(settings["gaps_out"]), 0, 128)
    settings["border_size"] = clamp(int(settings["border_size"]), 0, 12)
    settings["rounding"] = clamp(int(settings["rounding"]), 0, 32)
    settings["opacity"] = clamp(round(float(settings["opacity"]), 2), 0.30, 1.0)
    settings["inactive_opacity"] = clamp(round(float(settings["inactive_opacity"]), 2), 0.30, 1.0)
    settings["blur_size"] = clamp(int(settings["blur_size"]), 0, 20)
    settings["blur_passes"] = clamp(int(settings["blur_passes"]), 1, 5)
    settings["blur_enabled"] = bool(settings["blur_enabled"])
    settings["animations"] = bool(settings["animations"])
    settings["preserve_split"] = bool(settings["preserve_split"])
    if settings.get("layout") not in LAYOUTS:
        settings["layout"] = "dwindle"
    return settings


def bool_lua(value):
    return "true" if value else "false"


def lua_config(settings):
    return (
        "hl.config({\n"
        "  general = {\n"
        f"    gaps_in = {settings['gaps_in']},\n"
        f"    gaps_out = {settings['gaps_out']},\n"
        f"    border_size = {settings['border_size']},\n"
        f"    layout = \"{settings['layout']}\",\n"
        "  },\n"
        "  decoration = {\n"
        f"    rounding = {settings['rounding']},\n"
        f"    active_opacity = {settings['opacity']:.2f},\n"
        f"    inactive_opacity = {settings['inactive_opacity']:.2f},\n"
        "    blur = {\n"
        f"      enabled = {bool_lua(settings['blur_enabled'])},\n"
        f"      size = {settings['blur_size']},\n"
        f"      passes = {settings['blur_passes']},\n"
        "    },\n"
        "  },\n"
        f"  animations = {{ enabled = {bool_lua(settings['animations'])} }},\n"
        f"  dwindle = {{ preserve_split = {bool_lua(settings['preserve_split'])} }},\n"
        "})\n"
    )


def write_override(settings):
    try:
        OVERRIDE_FILE.parent.mkdir(parents=True, exist_ok=True)
        temp = OVERRIDE_FILE.with_suffix(".lua.tmp")
        temp.write_text(lua_config(settings))
        temp.replace(OVERRIDE_FILE)
    except OSError:
        pass


def persist(settings):
    try:
        STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
        STATE_FILE.write_text(json.dumps(settings, indent=2) + "\n")
    except OSError:
        pass
    write_override(settings)


def apply_live(settings):
    try:
        subprocess.run(
            ["hyprctl", "eval", lua_config(settings)],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=1.5,
        )
    except Exception:
        pass


def active_tag():
    try:
        result = subprocess.run(
            ["hyprctl", "-j", "activeworkspace"],
            capture_output=True, text=True, timeout=1.0)
        if result.returncode == 0:
            data = json.loads(result.stdout or "{}")
            return max(0, int(data.get("id") or 1) - 1)
    except Exception:
        pass
    return 0


def main():
    settings = load_settings()
    persist(settings)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit())
    buffered = b""
    last_state = None
    last_tag = None
    apply_deadline = None
    next_tag = 0.0

    def state_payload():
        return dict(
            settings,
            edge_animation=read_edge_animation(),
            tag=last_tag if last_tag is not None else active_tag(),
        )

    def emit(force=False):
        nonlocal last_state
        payload = state_payload()
        value = json.dumps(payload, separators=(",", ":"))
        if force or value != last_state:
            last_state = value
            print(value, flush=True)

    last_tag = active_tag()
    emit(True)
    try:
        while True:
            timeout = 0.5
            if apply_deadline is not None:
                timeout = max(0.0, min(timeout, apply_deadline - time.monotonic()))
            if b"\n" not in buffered:
                ready, _, _ = select.select([sys.stdin], [], [], timeout)
                if sys.stdin in ready:
                    chunk = sys.stdin.buffer.read1(4096)
                    if not chunk:
                        return
                    buffered += chunk
            while b"\n" in buffered:
                line, buffered = buffered.split(b"\n", 1)
                command = line.decode("utf-8", "replace").strip()
                if not command:
                    continue
                parts = command.split()
                name = parts[0]
                arg = parts[1] if len(parts) > 1 else ""
                changed = False
                edge_changed = False
                if name == "edge_animation":
                    if arg in EDGE_ANIMATIONS:
                        write_edge_animation(arg)
                        edge_changed = True
                elif name == "reset":
                    settings = dict(DEFAULTS)
                    write_edge_animation("off")
                    changed = True
                    edge_changed = True
                elif name == "layout" and arg in LAYOUTS:
                    settings["layout"] = arg
                    changed = True
                elif name in ("gaps_in", "gaps_out", "border", "rounding",
                              "blur_size", "blur_passes", "opacity",
                              "inactive_opacity", "blur", "animations",
                              "preserve_split"):
                    key = {
                        "border": "border_size",
                        "blur": "blur_enabled",
                    }.get(name, name)
                    try:
                        value = float(arg)
                        if key in ("opacity", "inactive_opacity"):
                            settings[key] = value
                        elif key in ("blur_enabled", "animations", "preserve_split"):
                            settings[key] = bool(int(value))
                        else:
                            settings[key] = int(value)
                        settings = normalize(settings)
                        changed = True
                    except (ValueError, TypeError):
                        pass
                if changed:
                    persist(settings)
                    apply_deadline = time.monotonic() + APPLY_DELAY
                    emit()
                elif edge_changed:
                    emit()
            now = time.monotonic()
            if now >= next_tag:
                tag = active_tag()
                next_tag = now + 0.75
                if tag != last_tag:
                    last_tag = tag
                    emit()
            if apply_deadline is not None and now >= apply_deadline:
                apply_deadline = None
                apply_live(settings)
            emit()
    finally:
        pass


if __name__ == "__main__":
    main()
