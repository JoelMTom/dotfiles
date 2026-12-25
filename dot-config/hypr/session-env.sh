#!/bin/sh
# Share the Wayland session environment with systemd user services and portals.
dbus-update-activation-environment --systemd \
    WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP \
    XDG_CONFIG_HOME XDG_RUNTIME_DIR QT_QPA_PLATFORMTHEME 2>/dev/null || true

systemctl --user import-environment \
    WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP \
    XDG_CONFIG_HOME XDG_RUNTIME_DIR QT_QPA_PLATFORMTHEME 2>/dev/null || true

systemctl --user restart xdg-desktop-portal.service 2>/dev/null || true
systemctl --user restart xdg-desktop-portal-hyprland.service 2>/dev/null || true

mkdir -p "$HOME/.config"
[ -f "$HOME/.config/quickshell-edge.json" ] || printf '{"animation": "off"}\n' > "$HOME/.config/quickshell-edge.json"
