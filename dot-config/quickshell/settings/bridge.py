"""Exchange live chadwm settings with QuickShell over X11 root properties."""

import json
import os
import select
import signal
import subprocess
import sys
import time
from pathlib import Path

from Xlib import X, display

CONFIG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", str(Path.home() / ".config")))
PICOM_STATE = CONFIG_HOME / "picom-settings.json"
EDGE_STATE = CONFIG_HOME / "quickshell-edge.json"
PICOM_SCRIPT = Path(__file__).resolve().parent / "picom-settings.py"
BLUR_APPLY_DELAY = 0.35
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


def read_picom_settings():
    settings = {"opacity": 1.0, "blur_strength": 0}
    try:
        data = json.loads(PICOM_STATE.read_text())
        if isinstance(data, dict):
            if "opacity" in data:
                settings["opacity"] = max(0.3, min(1.0, float(data["opacity"])))
            if "blur_strength" in data:
                settings["blur_strength"] = max(0, min(20, int(data["blur_strength"])))
    except (OSError, ValueError, TypeError, KeyError):
        pass
    return settings


def write_picom_settings(settings):
    try:
        PICOM_STATE.parent.mkdir(parents=True, exist_ok=True)
        PICOM_STATE.write_text(json.dumps(settings, indent=2) + "\n")
    except OSError:
        pass


def apply_picom_settings():
    try:
        subprocess.run(
            [sys.executable, str(PICOM_SCRIPT), "--apply"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=2.0,
        )
    except Exception:
        pass


def read_property(root, atom):
    prop = root.get_full_property(atom, X.AnyPropertyType)
    if prop is None:
        return None
    value = prop.value
    if isinstance(value, bytes):
        value = value.decode("utf-8", "replace")
    return value.rstrip("\x00")


def main():
    connection = display.Display()
    root = connection.screen().root
    command_atom = connection.intern_atom("_CHADWM_SETTINGS_COMMAND")
    state_atom = connection.intern_atom("_CHADWM_SETTINGS_STATE")
    string_atom = connection.intern_atom("STRING")

    signal.signal(signal.SIGTERM, lambda *_: sys.exit())
    root.change_attributes(event_mask=X.PropertyChangeMask)
    connection.flush()

    last = None
    buffered = b""
    apply_deadline = None

    def emit_state():
        nonlocal last
        raw = read_property(root, state_atom)
        data = {}
        if raw:
            try:
                parsed = json.loads(raw)
                if isinstance(parsed, dict):
                    data = parsed
            except ValueError:
                return
        data.update(read_picom_settings())
        data["edge_animation"] = read_edge_animation()
        value = json.dumps(data, separators=(",", ":"))
        if value != last:
            last = value
            print(value, flush=True)

    def handle_picom_command(command):
        nonlocal apply_deadline
        parts = command.split()
        if not parts:
            return False
        name = parts[0]
        if name == "edge_animation":
            if len(parts) > 1:
                write_edge_animation(parts[1])
            emit_state()
            return True
        if name == "reset":
            write_edge_animation("off")
            emit_state()
            return False
        if name not in ("opacity", "blurstrength", "blur"):
            return False
        settings = read_picom_settings()
        try:
            value = float(parts[1])
            if name == "opacity":
                settings["opacity"] = max(0.3, min(1.0, value))
                # window-opacity.py watches this file and updates windows directly;
                # opacity does not need a Picom reload.
                write_picom_settings(settings)
                emit_state()
                return True
            elif name == "blur":
                settings["blur_strength"] = 5 if value > 0 else 0
            else:
                settings["blur_strength"] = max(0, min(20, int(value)))
        except (IndexError, ValueError):
            return True
        write_picom_settings(settings)
        apply_deadline = time.monotonic() + BLUR_APPLY_DELAY
        emit_state()
        return True

    emit_state()
    try:
        while True:
            timeout = None
            if apply_deadline is not None:
                timeout = max(0.0, apply_deadline - time.monotonic())
            if b"\n" not in buffered and not connection.pending_events():
                ready, _, _ = select.select([connection, sys.stdin], [], [], timeout)
                if sys.stdin in ready:
                    chunk = sys.stdin.buffer.read1(4096)
                    if not chunk:
                        return
                    buffered += chunk
            if b"\n" in buffered:
                line, buffered = buffered.split(b"\n", 1)
                command = line.decode("utf-8", "replace").strip()
                if command and not handle_picom_command(command):
                    root.change_property(
                        command_atom, string_atom, 8, command.encode("utf-8")
                    )
                    connection.flush()
            while connection.pending_events():
                event = connection.next_event()
                if (
                    event.type == X.PropertyNotify
                    and event.atom in (state_atom, command_atom)
                ):
                    emit_state()
            if apply_deadline is not None and time.monotonic() >= apply_deadline:
                apply_deadline = None
                apply_picom_settings()
            emit_state()
    finally:
        connection.close()


if __name__ == "__main__":
    main()
