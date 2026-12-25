#!/bin/sh

xrdb=xrdb
xinitdir=/etc/X11/xinit
xclock=xclock
xterm=xterm
dwm=$HOME/.config/chadwm/scripts/run.sh
xmodmap=xmodmap

userresources=$HOME/.Xresources
usermodmap=$HOME/.Xmodmap
sysresources=$xinitdir/.Xresources
sysmodmap=$xinitdir/.Xmodmap


# merge in defaults and keymaps

if [ -f $sysresources ]; then
    if [ -x /usr/bin/cpp ] ; then
        $xrdb -merge $sysresources
    else
        $xrdb -nocpp -merge $sysresources
    fi
fi

if [ -f $sysmodmap ]; then
    $xmodmap $sysmodmap
fi

if [ -f "$userresources" ]; then
    if [ -x /usr/bin/cpp ] ; then
        $xrdb -merge "$userresources"
    else
        $xrdb -nocpp -merge "$userresources"
    fi
fi

if [ -f "$HOME/.config/theme/Xresources" ]; then
    $xrdb -merge "$HOME/.config/theme/Xresources" 2>/dev/null
fi

if [ -f "$usermodmap" ]; then
    $xmodmap "$usermodmap"
fi

# start some nice programs

if [ -d $xinitdir/xinitrc.d ] ; then
 for f in "$xinitdir/xinitrc.d"/?*.sh ; do
  [ -x "$f" ] && . "$f"
 done
 unset f
fi

# Make Qt apps use the same theme palette as the rest of the desktop.
if [ -f /usr/lib/qt6/plugins/platformthemes/libqt6ct.so ]; then
    export QT_QPA_PLATFORMTHEME=qt6ct
else
    export QT_QPA_PLATFORMTHEME=gtk3
fi
systemctl --user import-environment QT_QPA_PLATFORMTHEME

# xinitrc.d imports DISPLAY and XAUTHORITY into the user manager.
systemctl --user restart x11-lock.service x11-suspend.service quickshell-wallpaper.service quickshell-lockbg.service quickshell-power.service overlay-zorder.service window-opacity.service picom.service
systemctl --user restart xdg-desktop-portal.service xdg-desktop-portal-gtk.service 2>/dev/null

if [ -x /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 ]; then
    /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 &
fi

exec $dwm
