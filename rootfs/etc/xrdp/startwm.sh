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

# Clean session bus for xrdp (avoids black screen / stuck sessions).
unset DBUS_SESSION_BUS_ADDRESS

export XDG_RUNTIME_DIR="/tmp/runtime-$(id -u)"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"

exec dbus-run-session -- startxfce4
