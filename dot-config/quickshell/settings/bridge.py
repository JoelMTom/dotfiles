"""Exchange live chadwm settings with QuickShell over X11 root properties."""

import json
import select
import signal
import sys

from Xlib import X, display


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

    def emit_state():
        nonlocal last
        value = read_property(root, state_atom)
        if value:
            try:
                json.loads(value)
            except ValueError:
                return
            if value != last:
                last = value
                print(value, flush=True)

    emit_state()
    try:
        while True:
            if b"\n" not in buffered and not connection.pending_events():
                ready, _, _ = select.select([connection, sys.stdin], [], [])
                if sys.stdin in ready:
                    chunk = sys.stdin.buffer.read1(4096)
                    if not chunk:
                        return
                    buffered += chunk
            if b"\n" in buffered:
                line, buffered = buffered.split(b"\n", 1)
                command = line.decode("utf-8", "replace").strip()
                if command:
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
            emit_state()
    finally:
        connection.close()


if __name__ == "__main__":
    main()
