#!/bin/sh
# Start an XFCE session for xrdp with Arabic as the default locale.

if [ -r /etc/profile ]; then
    . /etc/profile
fi

export LANG="${LANG:-ar_SA.UTF-8}"
export LANGUAGE="${LANGUAGE:-ar:en}"
export LC_ALL="${LC_ALL:-ar_SA.UTF-8}"
export XDG_SESSION_TYPE=x11
export XDG_CURRENT_DESKTOP=XFCE
export DESKTOP_SESSION=xfce

# Critical for xrdp + XFCE black screen fixes
unset DBUS_SESSION_BUS_ADDRESS
unset XDG_RUNTIME_DIR

export XDG_RUNTIME_DIR="/tmp/runtime-$(id -u)"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"

# Prefer user .xsession if present
if [ -r "$HOME/.xsession" ]; then
    exec /bin/sh "$HOME/.xsession"
fi

exec dbus-run-session -- startxfce4
