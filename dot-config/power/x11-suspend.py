"""Use X11 input activity for idle time, and logind for lid events and sleep."""

import ctypes as C
import os
import subprocess

import dbus
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

IDLE_MS = 5 * 60 * 1000
LOGIN = "org.freedesktop.login1"
MANAGER = LOGIN + ".Manager"
PROPERTIES = "org.freedesktop.DBus.Properties"


class ScreenSaverInfo(C.Structure):
    # XScreenSaverInfo from X11/extensions/scrnsaver.h
    _fields_ = [
        ("window", C.c_ulong), ("state", C.c_int), ("kind", C.c_int),
        ("til_or_since", C.c_ulong), ("idle", C.c_ulong), ("eventMask", C.c_ulong),
    ]


def idle_reader():
    x11 = C.CDLL("libX11.so.6")
    xss = C.CDLL("libXss.so.1")
    x11.XOpenDisplay.restype = C.c_void_p
    x11.XDefaultRootWindow.argtypes = [C.c_void_p]
    x11.XDefaultRootWindow.restype = C.c_ulong
    xss.XScreenSaverQueryInfo.argtypes = [C.c_void_p, C.c_ulong, C.POINTER(ScreenSaverInfo)]
    display = x11.XOpenDisplay(None)
    if not display:
        raise RuntimeError("Cannot open X display")
    root = x11.XDefaultRootWindow(display)
    info = ScreenSaverInfo()

    def read():
        if not xss.XScreenSaverQueryInfo(display, root, C.byref(info)):
            raise RuntimeError("Cannot read X11 idle time")
        return info.idle

    return read


def main():
    DBusGMainLoop(set_as_default=True)
    bus = dbus.SystemBus()
    login = bus.get_object(LOGIN, "/org/freedesktop/login1")
    manager = dbus.Interface(login, MANAGER)
    props = dbus.Interface(login, PROPERTIES)
    session = dbus.Interface(bus.get_object(LOGIN, manager.GetSession("auto")), PROPERTIES)
    idle_ms = idle_reader()
    timer = None

    def suspend():
        try:
            if session.Get(LOGIN + ".Session", "Active") and not props.Get(MANAGER, "PreparingForSleep"):
                manager.Suspend(False)  # Never prompt or bypass sleep inhibitors.
        except dbus.DBusException as error:
            print(f"Suspend unavailable: {error}", flush=True)

    def check_idle():
        nonlocal timer
        remaining = IDLE_MS - idle_ms()
        if remaining <= 0:
            remaining = 30_000
            if "idle" not in props.Get(MANAGER, "BlockInhibited").split(":"):
                suspend()
        timer = GLib.timeout_add(remaining, check_idle)
        return GLib.SOURCE_REMOVE

    def show_unlock_prompt():
        # XSecureLock's prompt can time out while the laptop sleeps. USR2
        # brings it back without sending any keystrokes to the desktop.
        subprocess.run(["pkill", "-USR2", "-u", str(os.getuid()), "-x", "xsecurelock"])
        return GLib.SOURCE_REMOVE

    def sleep_changed(sleeping):
        # A wake-up need not generate keyboard or mouse input.
        nonlocal timer
        if timer is not None:
            GLib.source_remove(timer)
        timer = None if sleeping else GLib.timeout_add(IDLE_MS, check_idle)
        if not sleeping:
            GLib.timeout_add(1000, show_unlock_prompt)

    def lid_changed(interface, changed, invalidated):
        # logind already suspends on an undocked lid close, including on AC.
        if interface == MANAGER and changed.get("LidClosed") and props.Get(MANAGER, "Docked"):
            if props.Get(MANAGER, "HandleLidSwitchDocked") == "ignore":
                suspend()

    manager.connect_to_signal("PrepareForSleep", sleep_changed)
    props.connect_to_signal("PropertiesChanged", lid_changed)
    timer = GLib.timeout_add(IDLE_MS, check_idle)
    GLib.MainLoop().run()


if __name__ == "__main__":
    main()
